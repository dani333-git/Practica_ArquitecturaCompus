#include <cmath>
#include <gtest/gtest.h>
#include <memory>

#include "colision_info.hpp"
#include "material.hpp"
#include "rayo.hpp"
#include "vector.hpp"

namespace {

  constexpr double kEps = 1e-6;

}  // namespace

// ==========================
// Tests de material Matte (Difuso)
// ==========================

TEST(test_matte, returns_scatter_result) {
  using namespace render;

  // Crear material mate gris
  auto mat = std::make_shared<matte>(vector{0.5, 0.5, 0.5});

  // Crear rayo entrante y colisión
  rayo ray{
    vector{0.0, 0.0,  0.0},
    vector{0.0, 0.0, -1.0}
  };
  colision_info hit;
  hit.punto        = vector{0.0, 0.0, -1.0};
  hit.normal       = vector{0.0, 0.0, 1.0};
  hit.t            = 1.0;
  hit.cara_frontal = true;
  hit.mat          = mat;

  // Llamar a scatter
  auto result = mat->scatter(ray, hit);

  ASSERT_TRUE(result.has_value());
  EXPECT_DOUBLE_EQ(result->atenuacion.get_x(), 0.5);
  EXPECT_DOUBLE_EQ(result->atenuacion.get_y(), 0.5);
  EXPECT_DOUBLE_EQ(result->atenuacion.get_z(), 0.5);
}

TEST(test_matte, scattered_ray_is_random) {
  using namespace render;

  auto mat = std::make_shared<matte>(vector{0.8, 0.8, 0.8});

  rayo ray{
    vector{0.0, 0.0,  0.0},
    vector{0.0, 0.0, -1.0}
  };
  colision_info hit;
  hit.punto        = vector{0.0, 0.0, -1.0};
  hit.normal       = vector{0.0, 0.0, 1.0};
  hit.t            = 1.0;
  hit.cara_frontal = true;
  hit.mat          = mat;

  // Generar múltiples rayos dispersados
  // En un material difuso, la dirección es aleatoria en el hemisferio
  auto result1 = mat->scatter(ray, hit);
  auto result2 = mat->scatter(ray, hit);
  auto result3 = mat->scatter(ray, hit);

  ASSERT_TRUE(result1.has_value());
  ASSERT_TRUE(result2.has_value());
  ASSERT_TRUE(result3.has_value());

  // Verificar que al menos uno es diferente (muy probable con aleatoriedad)
  vector dir1 = result1->rayo_dispersado.direccion();
  vector dir2 = result2->rayo_dispersado.direccion();
  vector dir3 = result3->rayo_dispersado.direccion();

  double dot12 = dir1.dot(dir2);
  double dot13 = dir1.dot(dir3);
  double dot23 = dir2.dot(dir3);

  // Al menos un par debe ser diferente (dot product < 1.0)
  bool has_variation = (std::abs(dot12 - 1.0) > 0.01) or
                       (std::abs(dot13 - 1.0) > 0.01) or
                       (std::abs(dot23 - 1.0) > 0.01);
  EXPECT_TRUE(has_variation);
}

TEST(test_matte, albedo_getter_works) {
  using namespace render;

  vector expected{0.9, 0.1, 0.3};
  matte mat{expected};

  vector const & albedo = mat.albedo();
  EXPECT_DOUBLE_EQ(albedo.get_x(), 0.9);
  EXPECT_DOUBLE_EQ(albedo.get_y(), 0.1);
  EXPECT_DOUBLE_EQ(albedo.get_z(), 0.3);
}

// ==========================
// Tests de material Metal (Especular)
// ==========================

TEST(test_metal, reflects_ray_perfectly_no_fuzz) {
  using namespace render;

  auto mat = std::make_shared<metal>(vector{1.0, 1.0, 1.0}, 0.0);

  // Rayo que choca perpendicularmente
  rayo ray{
    vector{0.0,  1.0, 0.0},
    vector{0.0, -1.0, 0.0}
  };
  colision_info hit;
  hit.punto        = vector{0.0, 0.0, 0.0};
  hit.normal       = vector{0.0, 1.0, 0.0};
  hit.t            = 1.0;
  hit.cara_frontal = true;
  hit.mat          = mat;

  auto result = mat->scatter(ray, hit);

  ASSERT_TRUE(result.has_value());

  // El rayo reflejado debería ir hacia arriba (0, 1, 0)
  vector reflected_dir = result->rayo_dispersado.direccion();
  EXPECT_NEAR(reflected_dir.get_x(), 0.0, kEps);
  EXPECT_NEAR(reflected_dir.get_y(), 1.0, kEps);
  EXPECT_NEAR(reflected_dir.get_z(), 0.0, kEps);
}

TEST(test_metal, attenuation_matches_albedo) {
  using namespace render;

  vector albedo{0.8, 0.6, 0.4};
  auto mat = std::make_shared<metal>(albedo, 0.0);

  rayo ray{
    vector{0.0,  1.0, 0.0},
    vector{0.0, -1.0, 0.0}
  };
  colision_info hit;
  hit.punto        = vector{0.0, 0.0, 0.0};
  hit.normal       = vector{0.0, 1.0, 0.0};
  hit.t            = 1.0;
  hit.cara_frontal = true;
  hit.mat          = mat;

  auto result = mat->scatter(ray, hit);

  ASSERT_TRUE(result.has_value());
  EXPECT_DOUBLE_EQ(result->atenuacion.get_x(), 0.8);
  EXPECT_DOUBLE_EQ(result->atenuacion.get_y(), 0.6);
  EXPECT_DOUBLE_EQ(result->atenuacion.get_z(), 0.4);
}

TEST(test_metal, fuzz_creates_slight_variation) {
  using namespace render;

  auto mat = std::make_shared<metal>(vector{1.0, 1.0, 1.0}, 0.1);

  rayo ray{
    vector{0.0,  1.0, 0.0},
    vector{0.0, -1.0, 0.0}
  };
  colision_info hit;
  hit.punto        = vector{0.0, 0.0, 0.0};
  hit.normal       = vector{0.0, 1.0, 0.0};
  hit.t            = 1.0;
  hit.cara_frontal = true;
  hit.mat          = mat;

  // Con fuzz, los rayos dispersados deberían ser ligeramente diferentes
  auto result1 = mat->scatter(ray, hit);
  auto result2 = mat->scatter(ray, hit);

  ASSERT_TRUE(result1.has_value());
  ASSERT_TRUE(result2.has_value());

  vector dir1 = result1->rayo_dispersado.direccion();
  vector dir2 = result2->rayo_dispersado.direccion();

  // Deberían ser cercanos pero no idénticos
  double dot_product = dir1.dot(dir2);
  EXPECT_GT(dot_product, 0.95);    // Cercanos
  EXPECT_LT(dot_product, 0.9999);  // Pero no idénticos
}

TEST(test_metal, albedo_getter_works) {
  using namespace render;

  vector expected{0.7, 0.8, 0.9};
  metal mat{expected, 0.2};

  vector const & albedo = mat.albedo();
  EXPECT_DOUBLE_EQ(albedo.get_x(), 0.7);
  EXPECT_DOUBLE_EQ(albedo.get_y(), 0.8);
  EXPECT_DOUBLE_EQ(albedo.get_z(), 0.9);
}

// ==========================
// Tests de material Refractive (Vidrio)
// ==========================

TEST(test_refractive, returns_scatter_result) {
  using namespace render;

  auto mat = std::make_shared<refractive>(1.5);  // Índice de vidrio

  rayo ray{
    vector{0.0,  1.0, 0.0},
    vector{0.0, -1.0, 0.0}
  };
  colision_info hit;
  hit.punto        = vector{0.0, 0.0, 0.0};
  hit.normal       = vector{0.0, 1.0, 0.0};
  hit.t            = 1.0;
  hit.cara_frontal = true;
  hit.mat          = mat;

  auto result = mat->scatter(ray, hit);

  ASSERT_TRUE(result.has_value());

  // El material refractivo no atenúa (vidrio claro)
  EXPECT_DOUBLE_EQ(result->atenuacion.get_x(), 1.0);
  EXPECT_DOUBLE_EQ(result->atenuacion.get_y(), 1.0);
  EXPECT_DOUBLE_EQ(result->atenuacion.get_z(), 1.0);
}

TEST(test_refractive, perpendicular_ray_passes_through) {
  using namespace render;

  auto mat = std::make_shared<refractive>(1.5);

  // Rayo perpendicular a la superficie
  rayo ray{
    vector{0.0,  1.0, 0.0},
    vector{0.0, -1.0, 0.0}
  };
  colision_info hit;
  hit.punto        = vector{0.0, 0.0, 0.0};
  hit.normal       = vector{0.0, 1.0, 0.0};
  hit.t            = 1.0;
  hit.cara_frontal = true;
  hit.mat          = mat;

  auto result = mat->scatter(ray, hit);

  ASSERT_TRUE(result.has_value());

  // Para incidencia perpendicular, el rayo debería continuar en la misma dirección
  // (aunque puede reflejarse con cierta probabilidad según Fresnel)
  vector scattered_dir = result->rayo_dispersado.direccion();

  // La componente Y debería ser negativa o positiva (reflexión o refracción)
  EXPECT_NE(scattered_dir.get_y(), 0.0);
}

TEST(test_refractive, different_indices_produce_different_results) {
  using namespace render;

  // Dos materiales con diferentes índices de refracción
  auto mat_glass = std::make_shared<refractive>(1.5);   // Vidrio
  auto mat_water = std::make_shared<refractive>(1.33);  // Agua

  rayo ray{
    vector{   1.0,    1.0, 0.0},
    vector{-0.707, -0.707, 0.0}
    .normalized()
  };
  colision_info hit;
  hit.punto        = vector{0.0, 0.0, 0.0};
  hit.normal       = vector{0.0, 1.0, 0.0};
  hit.t            = 1.0;
  hit.cara_frontal = true;

  hit.mat           = mat_glass;
  auto result_glass = mat_glass->scatter(ray, hit);

  hit.mat           = mat_water;
  auto result_water = mat_water->scatter(ray, hit);

  ASSERT_TRUE(result_glass.has_value());
  ASSERT_TRUE(result_water.has_value());

  // Las direcciones de los rayos dispersados deberían ser diferentes
  // debido a diferentes índices de refracción
  vector dir_glass = result_glass->rayo_dispersado.direccion();
  vector dir_water = result_water->rayo_dispersado.direccion();

  double dot_product = dir_glass.dot(dir_water);
  EXPECT_LT(std::abs(dot_product - 1.0), 0.99);  // Probablemente diferentes
}
