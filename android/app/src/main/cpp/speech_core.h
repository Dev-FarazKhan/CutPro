#pragma once

#include <atomic>
#include <functional>
#include <string>
#include <utility>
#include <vector>

namespace cutpro {
constexpr int max_samples = 16000 * 300;

std::string transcribe(const std::string &model_path, const std::string &pcm_path,
                       const std::string &language, int threads, std::atomic_bool &cancelled,
                       const std::function<void(int)> &on_progress,
                       const std::vector<std::pair<int, int>> &windows = {}, int beam = 1,
                       bool align_to_audio = false);
}
