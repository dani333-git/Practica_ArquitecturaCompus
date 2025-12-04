#include <gtest/gtest.h>
#include <sstream>
#include <string>

#include "../../common/include/vector.hpp"
#include "../soa/include/soa_image.hpp"

// ==========================
// Tests de SoaImage
// ==========================

TEST(test_soa_image, constructor_creates_black_image) {
  SoaImage img{10, 10};

  std::ostringstream oss;
  img.save_to_ppm(oss);

  std::string output = oss.str();

  // Verificar cabecera
  EXPECT_TRUE(output.find("P3") != std::string::npos);
  EXPECT_TRUE(output.find("10 10") != std::string::npos);
  EXPECT_TRUE(output.find("255") != std::string::npos);

  // Una imagen recién creada debería tener píxeles negros (0 0 0)
  EXPECT_TRUE(output.find("0 0 0") != std::string::npos);
}

TEST(test_soa_image, set_pixel_works_for_single_pixel) {
  SoaImage img{1, 1};

  // Establecer píxel rojo
  render::vector red{1.0, 0.0, 0.0};
  img.set_pixel(0, 0, red);

  std::ostringstream oss;
  img.save_to_ppm(oss);

  std::string output = oss.str();

  // Buscar el valor RGB esperado
  EXPECT_TRUE(output.find("255 0 0") != std::string::npos);
}

TEST(test_soa_image, set_pixel_works_for_green) {
  SoaImage img{1, 1};

  render::vector green{0.0, 1.0, 0.0};
  img.set_pixel(0, 0, green);

  std::ostringstream oss;
  img.save_to_ppm(oss);

  std::string output = oss.str();

  EXPECT_TRUE(output.find("0 255 0") != std::string::npos);
}

TEST(test_soa_image, set_pixel_works_for_blue) {
  SoaImage img{1, 1};

  render::vector blue{0.0, 0.0, 1.0};
  img.set_pixel(0, 0, blue);

  std::ostringstream oss;
  img.save_to_ppm(oss);

  std::string output = oss.str();

  EXPECT_TRUE(output.find("0 0 255") != std::string::npos);
}

TEST(test_soa_image, set_pixel_works_for_white) {
  SoaImage img{1, 1};

  render::vector white{1.0, 1.0, 1.0};
  img.set_pixel(0, 0, white);

  std::ostringstream oss;
  img.save_to_ppm(oss);

  std::string output = oss.str();

  EXPECT_TRUE(output.find("255 255 255") != std::string::npos);
}

TEST(test_soa_image, set_pixel_clamps_values_above_one) {
  SoaImage img{1, 1};

  // Valores fuera de rango
  render::vector over{2.0, 3.0, 5.0};
  img.set_pixel(0, 0, over);

  std::ostringstream oss;
  img.save_to_ppm(oss);

  std::string output = oss.str();

  // Deberían saturarse a 255
  EXPECT_TRUE(output.find("255 255 255") != std::string::npos);
}

TEST(test_soa_image, set_pixel_clamps_values_below_zero) {
  SoaImage img{1, 1};

  // Valores negativos
  render::vector negative{-1.0, -0.5, -2.0};
  img.set_pixel(0, 0, negative);

  std::ostringstream oss;
  img.save_to_ppm(oss);

  std::string output = oss.str();

  // Deberían saturarse a 0
  EXPECT_TRUE(output.find("0 0 0") != std::string::npos);
}

TEST(test_soa_image, set_pixel_handles_fractional_values) {
  SoaImage img{1, 1};

  // Valor intermedio
  render::vector half{0.5, 0.5, 0.5};
  img.set_pixel(0, 0, half);

  std::ostringstream oss;
  img.save_to_ppm(oss);

  std::string output = oss.str();

  // 0.5 * 255.999 ≈ 127
  EXPECT_TRUE(output.find("127 127 127") != std::string::npos);
}

TEST(test_soa_image, multiple_pixels_in_2x2_image) {
  SoaImage img{2, 2};

  // Establecer diferentes colores en cada píxel
  img.set_pixel(0, 0, render::vector{1.0, 0.0, 0.0});  // Rojo (top-left)
  img.set_pixel(1, 0, render::vector{0.0, 1.0, 0.0});  // Verde (top-right)
  img.set_pixel(0, 1, render::vector{0.0, 0.0, 1.0});  // Azul (bottom-left)
  img.set_pixel(1, 1, render::vector{1.0, 1.0, 1.0});  // Blanco (bottom-right)

  std::ostringstream oss;
  img.save_to_ppm(oss);

  std::string output = oss.str();

  // Verificar cabecera
  EXPECT_TRUE(output.find("P3") != std::string::npos);
  EXPECT_TRUE(output.find("2 2") != std::string::npos);

  // Verificar que contiene todos los colores
  EXPECT_TRUE(output.find("255 0 0") != std::string::npos);      // Rojo
  EXPECT_TRUE(output.find("0 255 0") != std::string::npos);      // Verde
  EXPECT_TRUE(output.find("0 0 255") != std::string::npos);      // Azul
  EXPECT_TRUE(output.find("255 255 255") != std::string::npos);  // Blanco
}

TEST(test_soa_image, larger_image_dimensions) {
  SoaImage img{100, 50};

  // Establecer algunos píxeles
  img.set_pixel(0, 0, render::vector{1.0, 0.0, 0.0});
  img.set_pixel(99, 0, render::vector{0.0, 1.0, 0.0});
  img.set_pixel(0, 49, render::vector{0.0, 0.0, 1.0});
  img.set_pixel(99, 49, render::vector{1.0, 1.0, 1.0});

  std::ostringstream oss;
  img.save_to_ppm(oss);

  std::string output = oss.str();

  EXPECT_TRUE(output.find("P3") != std::string::npos);
  EXPECT_TRUE(output.find("100 50") != std::string::npos);
  EXPECT_TRUE(output.find("255") != std::string::npos);

  // La imagen debería tener 100 * 50 = 5000 píxeles
  // Cada línea tiene 3 números + newline
  auto line_count = static_cast<size_t>(std::count(output.begin(), output.end(), '\n'));
  EXPECT_GE(line_count, static_cast<size_t>(5'000));  // Al menos 5000 líneas de píxeles + cabecera
}

TEST(test_soa_image, save_to_ppm_format_is_correct) {
  SoaImage img{2, 1};

  img.set_pixel(0, 0, render::vector{1.0, 0.5, 0.25});
  img.set_pixel(1, 0, render::vector{0.1, 0.2, 0.3});

  std::ostringstream oss;
  img.save_to_ppm(oss);

  std::string output = oss.str();

  // Verificar formato PPM
  EXPECT_TRUE(output.substr(0, 2) == "P3");

  // Buscar la línea de dimensiones
  std::istringstream iss(output);
  std::string line;
  std::getline(iss, line);  // P3
  EXPECT_EQ(line, "P3");

  std::getline(iss, line);  // 2 1
  EXPECT_EQ(line, "2 1");

  std::getline(iss, line);  // 255
  EXPECT_EQ(line, "255");

  // Los siguientes valores deberían ser los píxeles
  std::getline(iss, line);
  EXPECT_TRUE(!line.empty());
}
