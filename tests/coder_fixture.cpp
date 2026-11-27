#include "supervisor_step.h"

#include <array>
#include <cmath>
#include <fstream>
#include <iostream>
#include <sstream>
#include <stdexcept>
#include <string>

template <std::size_t N>
std::array<double, N> row(const std::string& line) {
    std::istringstream input(line);
    std::array<double, N> values{};
    for (std::size_t i = 0; i < N; ++i) {
        std::string value;
        if (!std::getline(input, value, ',')) {
            throw std::runtime_error("missing fixture value");
        }
        values[i] = std::stod(value);
    }
    return values;
}

int main(int argc, char** argv) {
    if (argc != 3) {
        std::cerr << "usage: coder-fixture input.csv expected.csv\n";
        return 2;
    }
    std::ifstream input(argv[1]);
    std::ifstream expected(argv[2]);
    std::string frame, reference;
    std::array<double, 13> previous{};
    previous[11] = 1.0;
    const std::array<double, 4> settings{0.7, 0.3, 4.0, 1.8};
    unsigned tick = 0;
    while (std::getline(input, frame)) {
        if (!std::getline(expected, reference)) {
            throw std::runtime_error("missing reference row");
        }
        const auto values = row<19>(frame);
        const auto target = row<14>(reference);
        std::array<double, 13> next{};
        double state = 0;
        boolean_T enabled = false;
        supervisor_step(values.data(), previous.data(), settings.data(), 0.05,
                        next.data(), &state, &enabled);
        if (target[0] != ++tick || target[1] != state || target[2] != enabled) {
            throw std::runtime_error("supervisor mode mismatch");
        }
        for (std::size_t i = 0; i < 11; ++i) {
            if (std::abs(next[i] - target[i + 3]) > 1e-12) {
                throw std::runtime_error("supervisor position mismatch");
            }
        }
        previous = next;
    }
    if (tick == 0 || std::getline(expected, reference)) {
        throw std::runtime_error("fixture length mismatch");
    }
    std::cout << "MATLAB Coder C++ matched " << tick << " MATLAB supervisor rows on x86-64.\n";
}
