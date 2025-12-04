#include "image_diff.hpp"
#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <fstream>
#include <limits>
#include <optional>
#include <string>
#include <iostream>
#include <chrono>
#include <iomanip>

namespace render {
    namespace {
        constexpr double BYTE_MAX = 255.0;

        std::optional<std::string> read_token(std::istream & in) {
            std::string token;
            while (in >> token) {
                if (!token.empty() and token.front() == '#') {
                    std::string comment;
                    std::getline(in, comment);
                    continue;
                }
                return token;
            }
            return std::nullopt;
        }

        [[nodiscard]] std::uint8_t clamp_byte(double value) noexcept {
            value = std::clamp(value, 0.0, BYTE_MAX);
            return static_cast<std::uint8_t>(std::lround(value));
        }

        [[nodiscard]] bool parse_header(std::istream & in, std::size_t & width, std::size_t & height,
                                      double & max_value) {
            auto const magic = read_token(in);
            if (!magic.has_value() or *magic != "P3") {
                return false;
            }

            auto const width_token  = read_token(in);
            auto const height_token = read_token(in);
            if (!width_token.has_value() or !height_token.has_value()) {
                return false;
            }

            width  = static_cast<std::size_t>(std::stoul(*width_token));
            height = static_cast<std::size_t>(std::stoul(*height_token));

            auto const max_value_token = read_token(in);
            if (!max_value_token.has_value()) {
                return false;
            }

            max_value = static_cast<double>(std::stoul(*max_value_token));
            return max_value > 0.0;
        }

        [[nodiscard]] bool read_pixels(std::istream & in, std::size_t total, double scale,
                                     std::vector<Rgb8> & pixels) {
            for (std::size_t i = 0; i < total; ++i) {
                auto const r_token = read_token(in);
                auto const g_token = read_token(in);
                auto const b_token = read_token(in);
                if (!r_token.has_value() or !g_token.has_value() or !b_token.has_value()) {
                    return false;
                }

                double const r_value = static_cast<double>(std::stoi(*r_token)) * scale;
                double const g_value = static_cast<double>(std::stoi(*g_token)) * scale;
                double const b_value = static_cast<double>(std::stoi(*b_token)) * scale;
                pixels[i]            = Rgb8{clamp_byte(r_value), clamp_byte(g_value), clamp_byte(b_value)};
            }
            return true;
        }
    }  // namespace

    bool load_ppm(std::string const & path, std::vector<Rgb8> & pixels, std::size_t & width,
                  std::size_t & height) {
        std::ifstream file(path);
        if (!file.is_open()) {
            return false;
        }

        double max_value = 0.0;
        if (!parse_header(file, width, height, max_value)) {
            return false;
        }

        std::size_t const total = width * height;
        pixels.resize(total);

        double const scale = BYTE_MAX / max_value;
        return read_pixels(file, total, scale, pixels);
    }

    bool compute_difference(std::span<Rgb8 const> lhs, std::span<Rgb8 const> rhs,
                          ImageDifference & out) noexcept {
        if (lhs.size() != rhs.size()) {
            return false;
        }

        if (lhs.empty()) {
            out.max_difference = 0.0;
            out.rmse          = 0.0;
            return true;
        }

        double max_diff   = 0.0;
        double accum_sq   = 0.0;
        double const norm = 1.0 / static_cast<double>(lhs.size());

        for (std::size_t i = 0; i < lhs.size(); ++i) {
            auto const & a = lhs[i];
            auto const & b = rhs[i];

            double const diff = (std::abs(static_cast<int>(a.r) - static_cast<int>(b.r)) +
                               std::abs(static_cast<int>(a.g) - static_cast<int>(b.g)) +
                               std::abs(static_cast<int>(a.b) - static_cast<int>(b.b))) /
                              3.0;

            max_diff = std::max(max_diff, diff);
            accum_sq += diff * diff;
        }

        out.max_difference = max_diff;
        out.rmse          = std::sqrt(accum_sq * norm);
        return true;
    }

    bool is_within_thresholds(ImageDifference const & diff) noexcept {
        return diff.max_difference <=
                   MAX_ACCEPTABLE_PIXEL_DIFFERENCE + std::numeric_limits<double>::epsilon() and
               diff.rmse <= MAX_ACCEPTABLE_RMSE + std::numeric_limits<double>::epsilon();
    }
}  // namespace render
