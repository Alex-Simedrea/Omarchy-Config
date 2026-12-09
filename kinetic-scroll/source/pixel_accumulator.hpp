#pragma once
#include <cmath>

// Toolkit wheel adapters (Qt layer-shell, LibreOffice) round deltas to integer
// pixels, while smooth Wayland clients (Chromium, GTK4, Ghostty) accept full
// wl_fixed_t (1/256 px) precision. Accumulate to the chosen quantum so we never
// emit zero-sized movement and never lose sub-quantum travel.
struct PixelAccumulator {
    double remainder = 0;
    double take(double delta, double quantum = 1.0) {
        if (delta * remainder < 0)
            remainder = 0;
        remainder += delta;
        const double units = std::trunc(remainder / quantum);
        const double out   = units * quantum;
        remainder -= out;
        return out;
    }
    void reset() { remainder = 0; }
};
