#include "speech_core.h"

#include <atomic>
#include <exception>
#include <iostream>

int main(int argc, char **argv) {
    if (argc != 4) return 2;
    std::atomic_bool cancelled(false);
    try {
        std::cout << cutpro::transcribe(argv[1], argv[2], argv[3], 4, cancelled, [](int) {}) << '\n';
        return 0;
    } catch (const std::exception &error) {
        std::cerr << error.what() << '\n';
        return 1;
    }
}
