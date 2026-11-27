#pragma once

#include <algorithm>
#include <array>
#include <cmath>

constexpr std::size_t coordinate_count = 11;

struct Settings {
    double minimum_confidence;
    double maximum_age;
    unsigned calibration_ticks;
    double maximum_rate;
    double period;
};

struct Supervisor {
    enum Mode { initialize = 1, calibrate, idle, operate, degrade, fault, emergency };

    std::array<double, coordinate_count> position{};
    Mode mode = initialize;
    unsigned clean_ticks = 0;
    bool enabled = false;

    void update(const std::array<double, 19>& u, const Settings& settings) {
        const bool armed = u[14] == 1;
        const bool critical = u[15] != 1;
        const bool reset = u[17] == 1 && !armed;
        const bool valid = std::all_of(u.begin(), u.begin() + 13, [](double x) {
            return std::isfinite(x);
        }) && u[11] >= 0 && u[11] <= 1 && u[12] >= 0 &&
             u[12] <= settings.maximum_age && u[13] == 1;
        const bool trusted = valid && u[11] >= settings.minimum_confidence;
        enabled = false;

        if (u[16] != 0) {
            mode = emergency;
        } else if (mode == emergency) {
            if (reset && !critical) {
                mode = initialize;
                clean_ticks = 0;
            }
        } else if (critical) {
            mode = fault;
        } else if (mode == fault) {
            if (reset) {
                mode = initialize;
                clean_ticks = 0;
            }
        } else if (mode == initialize) {
            mode = calibrate;
            clean_ticks = 0;
        } else if (mode == calibrate) {
            clean_ticks = valid && !armed ? clean_ticks + 1 : 0;
            if (clean_ticks >= settings.calibration_ticks) {
                mode = idle;
            }
        } else if (!armed) {
            mode = idle;
        } else if (!trusted) {
            mode = degrade;
        } else if (mode == degrade) {
            mode = idle;
        } else if (u[18] == 1) {
            mode = operate;
            enabled = true;
            const double step = settings.maximum_rate * settings.period;
            for (std::size_t i = 0; i < position.size(); ++i) {
                const double target = std::clamp(u[i], -1.0, 1.0);
                position[i] += std::clamp(target - position[i], -step, step);
            }
        } else {
            mode = idle;
        }
    }
};
