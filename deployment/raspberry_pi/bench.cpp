#include "supervisor.hpp"

#include <array>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <stdexcept>
#include <string>

using Trial = std::array<std::array<double, 16>, 500>;
using Features = std::array<double, 32>;

template <std::size_t N>
std::array<double, N> read_row(const std::string& line) {
    std::array<double, N> values{};
    std::size_t start = 0;
    for (std::size_t i = 0; i < N; ++i) {
        const auto delimiter = line.find(',', start);
        if ((delimiter == std::string::npos) != (i + 1 == N)) {
            throw std::runtime_error("incorrect field count");
        }
        const auto field = line.substr(start, delimiter - start);
        std::size_t consumed = 0;
        values[i] = std::stod(field, &consumed);
        if (field.find_first_not_of(" \t\r", consumed) != std::string::npos ||
            !std::isfinite(values[i])) {
            throw std::runtime_error("invalid numeric field");
        }
        start = delimiter + 1;
    }
    return values;
}

std::ifstream open_input(const char* path) {
    std::ifstream input(path);
    if (!input) {
        throw std::runtime_error(std::string("cannot open ") + path);
    }
    return input;
}

Settings read_settings(const char* path) {
    auto input = open_input(path);
    std::string row;
    std::getline(input, row);
    const auto x = read_row<5>(row);
    if (x[0] < 0 || x[0] > 1 || x[1] < 0 || x[2] < 1 || x[2] > 1000 ||
        std::floor(x[2]) != x[2] || x[3] <= 0 || x[4] <= 0) {
        throw std::runtime_error("invalid supervisor settings");
    }
    return {x[0], x[1], static_cast<unsigned>(x[2]), x[3], x[4]};
}

Trial read_trial(const char* path) {
    auto input = open_input(path);
    std::string row;
    std::getline(input, row);
    const auto comma = row.find(',');
    const auto prefix = row.substr(0, comma);
    const bool indexed = prefix.empty() || prefix == "NaN" || prefix == "nan";
    const auto header = read_row<16>(indexed ? row.substr(comma + 1) : row);
    for (std::size_t i = 0; i < header.size(); ++i) {
        if (header[i] != static_cast<double>(i)) {
            throw std::runtime_error("expected channel indices 0 through 15");
        }
    }
    Trial trial{};
    for (std::size_t i = 0; i < trial.size(); ++i) {
        if (!std::getline(input, row)) {
            throw std::runtime_error("expected 500 samples");
        }
        if (indexed) {
            const auto indexed_sample = read_row<17>(row);
            if (indexed_sample.front() != static_cast<double>(i)) {
                throw std::runtime_error("unexpected EEG export sample index");
            }
            std::copy(indexed_sample.begin() + 1, indexed_sample.end(), trial[i].begin());
        } else {
            trial[i] = read_row<16>(row);
        }
    }
    if (std::getline(input, row)) {
        throw std::runtime_error("unexpected extra EEG sample");
    }
    return trial;
}

double synthetic_value(std::size_t t, std::size_t c) {
    const double phase = static_cast<double>(c) * 0.18;
    const double time = static_cast<double>(t) / 125.0;
    const double pi = std::acos(-1.0);
    return 8.0 * std::sin(2.0 * pi * 10.0 * time + phase) +
           4.0 * std::cos(2.0 * pi * 21.0 * time - phase);
}

Features band_power(const Trial& trial) {
    constexpr std::size_t width = 250;
    constexpr double nfft = 256;
    const double pi = std::acos(-1.0);
    std::array<double, width> taper{};
    double taper_power = 0;
    for (std::size_t t = 0; t < width; ++t) {
        taper[t] = 0.5 - 0.5 * std::cos(2 * pi * t / (width - 1));
        taper_power += taper[t] * taper[t];
    }
    Features power{};
    for (std::size_t c = 0; c < 16; ++c) {
        double mean = 0;
        for (const auto& sample : trial) {
            if (std::abs(sample[c]) > 500.0) {
                throw std::runtime_error("trial amplitude exceeds quality limit");
            }
            mean += sample[c] / trial.size();
        }
        double variance = 0;
        for (const auto& sample : trial) {
            variance += std::pow(sample[c] - mean, 2) / (trial.size() - 1);
        }
        if (std::sqrt(variance) < 0.05) {
            throw std::runtime_error("flat EEG channel");
        }
        for (std::size_t start = 0; start + width <= trial.size(); start += 31) {
            double window_mean = 0;
            for (std::size_t t = 0; t < width; ++t) {
                window_mean += trial[start + t][c] / width;
            }
            for (unsigned k = 0; k <= nfft / 2; ++k) {
                const double frequency = k * 125.0 / nfft;
                if (frequency < 8 || frequency >= 30) {
                    continue;
                }
                double real = 0;
                double imaginary = 0;
                for (std::size_t t = 0; t < width; ++t) {
                    const double value = (trial[start + t][c] - window_mean) * taper[t];
                    const double angle = 2 * pi * k * t / nfft;
                    real += value * std::cos(angle);
                    imaginary -= value * std::sin(angle);
                }
                const std::size_t feature = c + (frequency < 13 ? 0 : 16);
                constexpr double windows = 9;
                power[feature] += 2 * (real * real + imaginary * imaginary) /
                                  (nfft * taper_power * windows);
            }
        }
    }
    for (auto& value : power) {
        value = std::log(std::max(value, 1e-12));
    }
    return power;
}

void classify(const Trial& trial, const char* model) {
    auto input = open_input(model);
    std::string row;
    std::getline(input, row);
    auto scores = read_row<3>(row);
    for (const double power : band_power(trial)) {
        if (!std::getline(input, row)) {
            throw std::runtime_error("incomplete decoder coefficients");
        }
        const auto parameters = read_row<5>(row);
        if (parameters[1] <= 0) {
            throw std::runtime_error("invalid feature scale");
        }
        const double normalized = (power - parameters[0]) / parameters[1];
        for (std::size_t i = 0; i < scores.size(); ++i) {
            scores[i] += normalized * parameters[i + 2];
        }
    }
    if (std::getline(input, row)) {
        throw std::runtime_error("unexpected extra decoder coefficients");
    }
    std::cout << "CLH,CRH,rest\n"
              << scores[0] << ',' << scores[1] << ',' << scores[2] << '\n';
}

void replay(const char* settings, const char* file, const char* stop_marker) {
    const auto configuration = read_settings(settings);
    auto input = open_input(file);
    Supervisor state;
    std::string row;
    unsigned tick = 0;
    std::cout << "tick,mode,enabled,q1,q2,q3,q4,q5,q6,q7,q8,q9,q10,q11\n";
    while (std::getline(input, row) && !std::filesystem::exists(stop_marker)) {
        state.update(read_row<19>(row), configuration);
        std::cout << ++tick << ',' << state.mode << ',' << state.enabled;
        for (const double position : state.position) {
            std::cout << ',' << position;
        }
        std::cout << '\n';
    }
    if (input.bad() || !std::cout) {
        throw std::runtime_error("replay I/O failure");
    }
}

int main(int argc, char* argv[]) {
    std::cout << std::setprecision(17);
    try {
        if (argc == 5 && std::string(argv[1]) == "--replay") {
            replay(argv[2], argv[3], argv[4]);
        } else if (argc == 4 && std::string(argv[1]) == "--classify") {
            classify(read_trial(argv[3]), argv[2]);
        } else if (argc == 3 && std::string(argv[1]) == "--synthetic") {
            Trial trial{};
            for (std::size_t t = 0; t < trial.size(); ++t) {
                for (std::size_t c = 0; c < trial[t].size(); ++c) {
                    trial[t][c] = synthetic_value(t,c);
                }
            }
            classify(trial, argv[2]);
        } else {
            throw std::runtime_error("use --replay SETTINGS FRAMES STOP, "
                                     "--classify MODEL TRIAL, or --synthetic MODEL");
        }
    } catch (const std::exception& error) {
        std::cerr << "bench: " << error.what() << '\n';
        return EXIT_FAILURE;
    }
    return EXIT_SUCCESS;
}
