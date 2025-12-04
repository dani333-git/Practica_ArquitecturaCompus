#include <gtest/gtest.h>

#include "../../common/include/camera.hpp"
#include "../../common/include/esfera.hpp"
#include "../../common/include/material.hpp"
#include "../../common/include/rayo.hpp"
#include "../../common/include/scene.hpp"
#include "../../common/include/vector.hpp"

// ==========================
// Tests básicos de AoS (usando clases de common)
// ==========================

TEST(test_aos_integration, scene_with_aos_objects) {
  using namespace render;

  // Crear escena con enfoque AoS
  scene world;

  auto mat = std::make_shared<matte>(vector{0.5, 0.5, 0.5});

  // Añadir objetos a la escena
  world.add(std::make_shared<esfera>(vector{0.0, 0.0, -1.0}, 0.5, mat));

  // Lanzar rayo
  rayo ray{vector{0.0, 0.0, 0.0}, vector{0.0, 0.0, -1.0}};

  auto hit = world.hit(ray, 0.001, 1000.0);
  ASSERT_TRUE(hit.has_value());
  EXPECT_GT(hit->t, 0.0);
}

TEST(test_aos_integration, camera_ray_generation) {
  using namespace render;

  // Crear cámara
  vector lookfrom{0.0, 0.0, 1.0};
  vector lookat{0.0, 0.0, -1.0};
  vector vup{0.0, 1.0, 0.0};
  double vfov   = 90.0;
  double aspect = 16.0 / 9.0;

  camera cam{lookfrom, lookat, vup, vfov, aspect};

  // Generar rayo del centro
  rayo r = cam.get_ray(0.5, 0.5);

  // Verificar que el origen es correcto
  EXPECT_DOUBLE_EQ(r.origen().get_x(), 0.0);
  EXPECT_DOUBLE_EQ(r.origen().get_y(), 0.0);
  EXPECT_DOUBLE_EQ(r.origen().get_z(), 1.0);

  // Verificar que apunta hacia -Z
  vector forward{0.0, 0.0, -1.0};
  double d = r.direccion().dot(forward);
  EXPECT_GT(d, 0.99);
}

TEST(test_aos_integration, material_scatter_works) {
  using namespace render;

  auto mat = std::make_shared<matte>(vector{0.8, 0.3, 0.3});

  rayo ray{vector{0.0, 0.0, 0.0}, vector{0.0, 0.0, -1.0}};

  colision_info hit;
  hit.punto        = vector{0.0, 0.0, -1.0};
  hit.normal       = vector{0.0, 0.0, 1.0};
  hit.t            = 1.0;
  hit.cara_frontal = true;
  hit.mat          = mat;

  auto result = mat->scatter(ray, hit);
  ASSERT_TRUE(result.has_value());

  // Verificar atenuación
  EXPECT_DOUBLE_EQ(result->atenuacion.get_x(), 0.8);
  EXPECT_DOUBLE_EQ(result->atenuacion.get_y(), 0.3);
  EXPECT_DOUBLE_EQ(result->atenuacion.get_z(), 0.3);
}

TEST(test_aos_integration, multiple_objects_nearest_hit) {
  using namespace render;

  scene world;

  auto mat1 = std::make_shared<matte>(vector{1.0, 0.0, 0.0});
  auto mat2 = std::make_shared<matte>(vector{0.0, 1.0, 0.0});

  // Esfera cercana
  world.add(std::make_shared<esfera>(vector{0.0, 0.0, -2.0}, 0.5, mat1));
  // Esfera lejana
  world.add(std::make_shared<esfera>(vector{0.0, 0.0, -5.0}, 0.5, mat2));

  rayo ray{vector{0.0, 0.0, 0.0}, vector{0.0, 0.0, -1.0}};

  auto hit = world.hit(ray, 0.001, 1000.0);
  ASSERT_TRUE(hit.has_value());

  // Debe golpear la esfera cercana (mat1)
  EXPECT_EQ(hit->mat, mat1);
  EXPECT_LT(hit->t, 2.0);
}

TEST(test_aos_integration, metal_material_reflection) {
  using namespace render;

  auto mat = std::make_shared<metal>(vector{0.8, 0.8, 0.8}, 0.0);

  rayo ray{vector{0.0, 1.0, 0.0}, vector{0.0, -1.0, 0.0}};

  colision_info hit;
  hit.punto        = vector{0.0, 0.0, 0.0};
  hit.normal       = vector{0.0, 1.0, 0.0};
  hit.t            = 1.0;
  hit.cara_frontal = true;
  hit.mat          = mat;

  auto result = mat->scatter(ray, hit);
  ASSERT_TRUE(result.has_value());

  // El rayo debe reflejarse hacia arriba
  vector reflected_dir = result->rayo_dispersado.direccion();
  EXPECT_GT(reflected_dir.get_y(), 0.9);
}

TEST(test_aos_integration, refractive_material_scatter) {
  using namespace render;

  auto mat = std::make_shared<refractive>(1.5);

  rayo ray{vector{0.0, 1.0, 0.0}, vector{0.0, -1.0, 0.0}};

  colision_info hit;
  hit.punto        = vector{0.0, 0.0, 0.0};
  hit.normal       = vector{0.0, 1.0, 0.0};
  hit.t            = 1.0;
  hit.cara_frontal = true;
  hit.mat          = mat;

  auto result = mat->scatter(ray, hit);
  ASSERT_TRUE(result.has_value());

  // Vidrio no atenúa
  EXPECT_DOUBLE_EQ(result->atenuacion.get_x(), 1.0);
  EXPECT_DOUBLE_EQ(result->atenuacion.get_y(), 1.0);
  EXPECT_DOUBLE_EQ(result->atenuacion.get_z(), 1.0);
}
