#include <filesystem>
#include <fstream>
#include <gtest/gtest.h>
#include <string>

#include "config.hpp"

namespace {

  // Clase helper para crear archivos temporales de configuración
  class TempConfigFile {
  public:
    explicit TempConfigFile(std::string const & content) {
      path_ = std::filesystem::temp_directory_path() /
              ("test_config_" + std::to_string(std::rand()) + ".txt");
      std::ofstream ofs(path_);
      ofs << content;
    }

    ~TempConfigFile() { std::filesystem::remove(path_); }

    [[nodiscard]] std::string path() const { return path_.string(); }

  private:
    std::filesystem::path path_;
  };

}  // namespace

// ==========================
// Tests de carga de configuración válida
// ==========================

TEST(test_config_parser, loads_default_values) {
  // Archivo de configuración vacío debe cargar valores por defecto
  TempConfigFile temp("");
  Config cfg = load_config(temp.path());

  EXPECT_EQ(cfg.aspect_ratio[0], 16);
  EXPECT_EQ(cfg.aspect_ratio[1], 9);
  EXPECT_EQ(cfg.image_width, 1'920);
  EXPECT_DOUBLE_EQ(cfg.gamma, 2.2);
  EXPECT_EQ(cfg.samples_per_pixel, 20);
  EXPECT_EQ(cfg.max_depth, 5);
}

TEST(test_config_parser, loads_custom_image_width) {
  TempConfigFile temp("image_width: 800\n");
  Config cfg = load_config(temp.path());
  EXPECT_EQ(cfg.image_width, 800);
}

TEST(test_config_parser, loads_custom_gamma) {
  TempConfigFile temp("gamma: 2.4\n");
  Config cfg = load_config(temp.path());
  EXPECT_DOUBLE_EQ(cfg.gamma, 2.4);
}

TEST(test_config_parser, loads_custom_samples_per_pixel) {
  TempConfigFile temp("samples_per_pixel: 100\n");
  Config cfg = load_config(temp.path());
  EXPECT_EQ(cfg.samples_per_pixel, 100);
}

TEST(test_config_parser, loads_custom_max_depth) {
  TempConfigFile temp("max_depth: 10\n");
  Config cfg = load_config(temp.path());
  EXPECT_EQ(cfg.max_depth, 10);
}

TEST(test_config_parser, loads_aspect_ratio) {
  TempConfigFile temp("aspect_ratio: 4 3\n");
  Config cfg = load_config(temp.path());
  EXPECT_EQ(cfg.aspect_ratio[0], 4);
  EXPECT_EQ(cfg.aspect_ratio[1], 3);
}

TEST(test_config_parser, loads_camera_position) {
  TempConfigFile temp("camera_position: 1.0 2.0 3.0\n");
  Config cfg = load_config(temp.path());
  EXPECT_DOUBLE_EQ(cfg.camera_position[0], 1.0);
  EXPECT_DOUBLE_EQ(cfg.camera_position[1], 2.0);
  EXPECT_DOUBLE_EQ(cfg.camera_position[2], 3.0);
}

TEST(test_config_parser, loads_camera_target) {
  TempConfigFile temp("camera_target: 0.5 0.5 0.5\n");
  Config cfg = load_config(temp.path());
  EXPECT_DOUBLE_EQ(cfg.camera_target[0], 0.5);
  EXPECT_DOUBLE_EQ(cfg.camera_target[1], 0.5);
  EXPECT_DOUBLE_EQ(cfg.camera_target[2], 0.5);
}

TEST(test_config_parser, loads_field_of_view) {
  TempConfigFile temp("field_of_view: 45.0\n");
  Config cfg = load_config(temp.path());
  EXPECT_DOUBLE_EQ(cfg.field_of_view, 45.0);
}

TEST(test_config_parser, loads_background_colors) {
  TempConfigFile temp("background_dark_color: 0.1 0.2 0.3\n"
                      "background_light_color: 0.8 0.9 1.0\n");
  Config cfg = load_config(temp.path());

  EXPECT_DOUBLE_EQ(cfg.background_dark_color[0], 0.1);
  EXPECT_DOUBLE_EQ(cfg.background_dark_color[1], 0.2);
  EXPECT_DOUBLE_EQ(cfg.background_dark_color[2], 0.3);

  EXPECT_DOUBLE_EQ(cfg.background_light_color[0], 0.8);
  EXPECT_DOUBLE_EQ(cfg.background_light_color[1], 0.9);
  EXPECT_DOUBLE_EQ(cfg.background_light_color[2], 1.0);
}

TEST(test_config_parser, loads_multiple_values) {
  TempConfigFile temp("image_width: 1600\n"
                      "gamma: 1.8\n"
                      "samples_per_pixel: 50\n"
                      "max_depth: 25\n");
  Config cfg = load_config(temp.path());

  EXPECT_EQ(cfg.image_width, 1'600);
  EXPECT_DOUBLE_EQ(cfg.gamma, 1.8);
  EXPECT_EQ(cfg.samples_per_pixel, 50);
  EXPECT_EQ(cfg.max_depth, 25);
}

TEST(test_config_parser, ignores_comments) {
  TempConfigFile temp("# Esto es un comentario\n"
                      "image_width: 800\n"
                      "# Otro comentario\n"
                      "gamma: 2.0\n");
  Config cfg = load_config(temp.path());

  EXPECT_EQ(cfg.image_width, 800);
  EXPECT_DOUBLE_EQ(cfg.gamma, 2.0);
}

TEST(test_config_parser, ignores_empty_lines) {
  TempConfigFile temp("\n"
                      "image_width: 800\n"
                      "\n"
                      "\n"
                      "gamma: 2.0\n"
                      "\n");
  Config cfg = load_config(temp.path());

  EXPECT_EQ(cfg.image_width, 800);
  EXPECT_DOUBLE_EQ(cfg.gamma, 2.0);
}
