#include "speech_core.h"
#include "whisper.h"

#include <algorithm>
#include <array>
#include <cctype>
#include <cstdint>
#include <fstream>
#include <memory>
#include <sstream>
#include <stdexcept>
#include <vector>

namespace cutpro {
namespace {
struct Word {
    std::string text;
    int64_t start = -1;
    int64_t end = -1;
    int64_t point = -1;
    int64_t aligned_start = -1;
    bool estimated = false;
};

void quoted(std::ostream &out, const std::string &value) {
    out << '"';
    constexpr char hex[] = "0123456789abcdef";
    for (const unsigned char ch : value) {
        if (ch == '"' || ch == '\\') {
            out << '\\' << ch;
        } else if (ch < 32) {
            out << "\\u00" << hex[ch >> 4] << hex[ch & 15];
        } else {
            out << ch;
        }
    }
    out << '"';
}

void timed_text(std::ostream &out, const std::string &text, int64_t start, int64_t end) {
    out << "{\"startMs\":" << start * 10 << ",\"endMs\":" << end * 10 << ",\"text\":";
    quoted(out, text);
}

std::vector<Word> words(whisper_context *context, int segment, int64_t start, int64_t end,
                        bool align_to_audio) {
    std::vector<Word> result;
    Word word;
    auto finish = [&] {
        if (!word.text.empty()) result.push_back(std::move(word));
        word = {};
    };
    for (int i = 0; i < whisper_full_n_tokens(context, segment); ++i) {
        const auto token = whisper_full_get_token_data(context, segment, i);
        if (token.id >= whisper_token_eot(context)) continue;
        const char *raw = whisper_full_get_token_text(context, segment, i);
        if (!raw || !*raw) continue;
        const auto t0 = whisper_full_get_token_t0(context, segment, i);
        const auto t1 = whisper_full_get_token_t1(context, segment, i);
        for (const unsigned char ch : std::string(raw)) {
            if (std::isspace(ch)) {
                finish();
                continue;
            }
            if (word.text.empty()) word.aligned_start = token.t_dtw;
            word.text += static_cast<char>(ch);
            if (t0 >= 0 && t1 > t0) {
                if (word.start < 0) word.start = std::max(start, t0);
                word.end = std::max(word.end, std::min(end, t1));
            } else if (t0 == t1 && t0 >= start && t0 <= end && word.point < 0) {
                word.point = t0;
            }
        }
    }
    finish();
    if (align_to_audio) {
        std::vector<Word> aligned;
        std::string leading;
        bool has_anchor = false;
        for (const auto &candidate : result) {
            const auto point = candidate.aligned_start;
            const bool fits = point >= start && point < end &&
                (aligned.empty() || point > aligned.back().start);
            if (fits) {
                if (!leading.empty()) {
                    if (start < point) {
                        aligned.push_back({std::move(leading), start, point, -1, -1, true});
                        leading.clear();
                    } else {
                        leading += ' ';
                    }
                }
                if (!aligned.empty()) aligned.back().end = point;
                aligned.push_back({leading + candidate.text, point, end, -1, -1, !leading.empty()});
                leading.clear();
                has_anchor = true;
            } else if (!aligned.empty()) {
                aligned.back().text += ' ' + candidate.text;
                aligned.back().estimated = true;
            } else {
                if (!leading.empty()) leading += ' ';
                leading += candidate.text;
            }
        }
        if (has_anchor) return aligned;
    }
    auto previous_end = start;
    for (size_t i = 0; i < result.size(); ++i) {
        auto &current = result[i];
        if (current.end <= current.start && current.point >= previous_end) {
            // Use the next real boundary, allowing at most 80 ms for a point.
            auto upper = end;
            if (i + 1 < result.size()) {
                const auto &next = result[i + 1];
                const auto bound = next.start >= 0 ? next.start : next.point;
                if (bound >= 0) upper = std::min(upper, bound);
            }
            current.start = current.point;
            current.end = std::min(current.point + 8, upper);
            current.estimated = true;
        }
        if (current.start < previous_end || current.end > end ||
            current.end <= current.start) return {};
        previous_end = current.end;
        if (align_to_audio) current.estimated = true;
    }
    return result;
}

std::vector<float> read_pcm(const std::string &path, int from_ms, int to_ms, const std::atomic_bool &cancelled) {
    std::ifstream input(path, std::ios::binary | std::ios::ate);
    const auto available = static_cast<std::streamoff>(input.tellg());
    const auto from = std::streamoff(from_ms) * 32;
    const auto to = to_ms < 0 ? available : std::min(available, std::streamoff(to_ms) * 32);
    const auto bytes = to - from;
    if (!input || from < 0 || bytes < 3200 || bytes > 2 * max_samples || bytes % 2 != 0) {
        throw std::runtime_error("Each speech window needs between 0.1 seconds and five minutes of audio.");
    }
    input.seekg(from);
    std::vector<float> samples(static_cast<size_t>(bytes / 2));
    std::array<unsigned char, 32768> block{};
    for (size_t offset = 0; offset < samples.size();) {
        if (cancelled.load()) throw std::runtime_error("Caption generation cancelled.");
        const auto count = std::min(block.size() / 2, samples.size() - offset);
        if (!input.read(reinterpret_cast<char *>(block.data()), static_cast<std::streamsize>(count * 2))) {
            throw std::runtime_error("Could not read the extracted speech window.");
        }
        for (size_t i = 0; i < count; ++i) {
            const unsigned value = block[2 * i] | (unsigned(block[2 * i + 1]) << 8);
            samples[offset + i] = (value < 32768 ? float(value) : float(value) - 65536.0f) / 32768.0f;
        }
        offset += count;
    }
    return samples;
}

}

std::string transcribe(const std::string &model_path, const std::string &pcm_path,
                       const std::string &language, int threads, std::atomic_bool &cancelled,
                       const std::function<void(int)> &on_progress,
                       const std::vector<std::pair<int, int>> &windows, int beam, bool align_to_audio) {
    auto ensure_running = [&] {
        if (cancelled.load()) throw std::runtime_error("Caption generation cancelled.");
    };
    ensure_running();
    if (language != "en" && language != "ur" && language != "auto") {
        throw std::runtime_error("Choose English, Urdu, or automatic detection for offline transcription.");
    }
    auto model = whisper_context_default_params();
    model.use_gpu = false;
    if (align_to_audio) {
        if (model_path.find("ggml-tiny-") != std::string::npos) {
            model.dtw_aheads_preset = WHISPER_AHEADS_TINY;
        } else if (model_path.find("ggml-base-") != std::string::npos) {
            model.dtw_aheads_preset = WHISPER_AHEADS_BASE;
        } else if (model_path.find("ggml-small-") != std::string::npos) {
            model.dtw_aheads_preset = WHISPER_AHEADS_SMALL;
        }
        model.dtw_token_timestamps = model.dtw_aheads_preset != WHISPER_AHEADS_NONE;
    }
    std::unique_ptr<whisper_context, decltype(&whisper_free)> context(
        whisper_init_from_file_with_params(model_path.c_str(), model), whisper_free);
    if (!context) throw std::runtime_error("Whisper could not load the installed model.");
    ensure_running();
    auto params = whisper_full_default_params(beam > 1 ? WHISPER_SAMPLING_BEAM_SEARCH : WHISPER_SAMPLING_GREEDY);
    if (beam > 1) params.beam_search.beam_size = std::clamp(beam, 2, 5);
    if (language == "ur") params.greedy.best_of = 1;
    params.no_context = !windows.empty();
    params.n_threads = std::clamp(threads, 1, 4);
    params.language = language.c_str();
    params.translate = false;
    params.token_timestamps = true;
    params.print_progress = false;
    params.print_realtime = false;
    params.print_timestamps = false;
    params.print_special = false;
    params.abort_callback = [](void *data) { return static_cast<std::atomic_bool *>(data)->load(); };
    params.abort_callback_user_data = &cancelled;
    params.progress_callback = [](whisper_context *, whisper_state *, int progress, void *data) {
        (*static_cast<const std::function<void(int)> *>(data))(progress);
    };
    std::ostringstream out;
    const auto infer = [&](int from, int to, int index, int count) {
        const auto samples = read_pcm(pcm_path, from, to, cancelled);
        std::function<void(int)> progress = [&](int value) {
            on_progress((100 * index + std::clamp(value, 0, 100)) / count);
        };
        params.progress_callback_user_data = &progress;
        const int status = whisper_full(context.get(), params, samples.data(), int(samples.size()));
        ensure_running();
        if (status != 0) throw std::runtime_error("Whisper inference could not complete on this device.");
        out << '[';
    bool first = true;
    for (int i = 0; i < whisper_full_n_segments(context.get()); ++i) {
        const char *text = whisper_full_get_segment_text(context.get(), i);
        const auto start = whisper_full_get_segment_t0(context.get(), i);
        const auto end = std::min<int64_t>(whisper_full_get_segment_t1(context.get(), i), samples.size() / 160);
        if (!text || !*text || end <= start) continue;
        if (!first) out << ',';
        first = false;
        const auto timed_words = words(context.get(), i, start, end, model.dtw_token_timestamps);
        const auto caption_start = timed_words.empty() || !model.dtw_token_timestamps
            ? start : timed_words.front().start;
        timed_text(out, text, caption_start, end);
        out << ",\"words\":[";
        bool first_word = true;
        for (const auto &word : timed_words) {
            if (!first_word) out << ',';
            first_word = false;
            timed_text(out, word.text, word.start, word.end);
            if (word.estimated) out << ",\"estimated\":true";
            out << '}';
        }
        out << "]}";
    }
        out << ']';
    };
    if (windows.empty()) {
        infer(0, -1, 0, 1);
    } else {
        if (windows.size() > 720) throw std::runtime_error("The timeline is too long to caption in one pass.");
        out << '[';
        for (size_t i = 0; i < windows.size(); ++i) {
            if (i) out << ',';
            infer(windows[i].first, windows[i].second, static_cast<int>(i), static_cast<int>(windows.size()));
            if (out.tellp() > 16 * 1024 * 1024) throw std::runtime_error("The speech result exceeded its memory budget.");
        }
        out << ']';
    }
    return out.str();
}
} // namespace cutpro
