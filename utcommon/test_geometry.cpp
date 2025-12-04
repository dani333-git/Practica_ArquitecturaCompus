#include <gtest/gtest.h>
#include <limits>
#include <memory>

#include "camera.hpp"
#include "esfera.hpp"
#include "material.hpp"
#include "rayo.hpp"
#include "scene.hpp"
#include "vector.hpp"

namespace {

}  // namespace

// ==========================
// Tests de esfera::hit
// ==========================

TEST(test_esfera, hit_intersection_exists) {
  using namespace render;
  auto mat = std::make_shared<matte>(vector{0.8, 0.8, 0.8});
  esfera s{vector{0.0, 0.0, -1.0}, 0.5, mat};

  rayo ray{vector{0.0, 0.0, 1.0}, vector{0.0, 0.0, -1.0}};

  auto hit = s.hit(ray, /*t_min=*/1e-3, /*t_max=*/std::numeric_limits<double>::infinity());
  ASSERT_TRUE(hit.has_value());

  // Raíz más cercana esperada ~1.5
  EXPECT_NEAR(hit->t, 1.5, 1e-6);
  EXPECT_TRUE(hit->cara_frontal);  // Rayo desde fuera
}

TEST(test_esfera, no_hit_miss) {
  using namespace render;
  auto mat = std::make_shared<matte>(vector{0.8, 0.8, 0.8});
  esfera s{vector{0.0, 100.0, -1.0}, 0.5, mat};

  rayo ray{vector{0.0, 0.0, 1.0}, vector{0.0, 0.0, -1.0}};
  auto hit = s.hit(ray, 1e-3, std::numeric_limits<double>::infinity());
  EXPECT_FALSE(hit.has_value());
}

TEST(test_esfera, tangent_delta_zero) {
  using namespace render;
  auto mat = std::make_shared<matte>(vector{0.8, 0.8, 0.8});
  esfera s{vector{0.0, 0.0, -1.0}, 0.5, mat};

  // Rayo tangente: paralelo al eje Z, desplazado en X a 0.5 (radio)
  rayo ray{vector{0.5, 0.0, 1.0}, vector{0.0, 0.0, -1.0}};
  auto hit = s.hit(ray, 1e-3, std::numeric_limits<double>::infinity());
  EXPECT_TRUE(hit.has_value());
}

// ==========================
// Tests de scene::hit
// ==========================

TEST(test_scene, returns_nearest_hit) {
  using namespace render;
  scene world;
  auto mat = std::make_shared<matte>(vector{0.8, 0.8, 0.8});

  // Esfera cercana y lejana en la misma dirección
  world.add(std::make_shared<esfera>(vector{0.0, 0.0, -1.0}, 0.5, mat));   // ~t=1.5
  world.add(std::make_shared<esfera>(vector{0.0, 0.0, -3.0}, 0.5, mat));   // ~t=3.5

  rayo ray{vector{0.0, 0.0, 1.0}, vector{0.0, 0.0, -1.0}};
  auto hit = world.hit(ray, 1e-3, std::numeric_limits<double>::infinity());
  ASSERT_TRUE(hit.has_value());
  EXPECT_NEAR(hit->t, 1.5, 1e-6);
}

// ==========================
// Tests de camera::get_ray
// ==========================

TEST(test_camera, center_ray_points_forward) {
  using namespace render;

  // Cámara típica
  vector lookfrom{0.0, 0.0, 1.0};
  vector lookat{0.0, 0.0, -1.0};
  vector vup{0.0, 1.0, 0.0};
  double vfov = 90.0;
  double aspect = 16.0 / 9.0;
  camera cam{lookfrom, lookat, vup, vfov, aspect};

  // Rayo del centro de la imagen
  rayo r = cam.get_ray(0.5, 0.5);

  // Debe apuntar aproximadamente hacia -Z
  render::vector forward{0.0, 0.0, -1.0};
  double d = r.direccion().dot(forward);
  EXPECT_GT(d, 0.99);               // muy alineado
  EXPECT_NEAR(r.direccion().get_x(), 0.0, 1e-8);
  EXPECT_NEAR(r.direccion().get_y(), 0.0, 1e-8);
}
