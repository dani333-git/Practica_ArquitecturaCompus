#include <filesystem>
#include <fstream>
#include <gtest/gtest.h>
#include <limits>
#include <memory>

#include "../../common/include/material.hpp"
#include "../../common/include/rayo.hpp"
#include "../../common/include/vector.hpp"
#include "../../soa/include/soa_scene.hpp"

namespace {

  constexpr double kEps = 1e-6;

  // Clase helper para crear archivos temporales de escena
  class TempSceneFile {
  public:
    explicit TempSceneFile(std::string const & content) {
      path_ = std::filesystem::temp_directory_path() /
              ("test_scene_" + std::to_string(std::rand()) + ".txt");
      std::ofstream ofs(path_);
      ofs << content;
    }

    ~TempSceneFile() { std::filesystem::remove(path_); }

    [[nodiscard]] std::string path() const { return path_.string(); }

  private:
    std::filesystem::path path_;
  };

}  // namespace

// ==========================
// Tests de SoaScene
// ==========================

TEST(test_soa_scene, constructor_creates_empty_scene) {
  soa::SoaScene scene;

  // Una escena vacía no debería tener esferas ni cilindros
  EXPECT_EQ(scene.sphere_count(), 0U);
  EXPECT_EQ(scene.cylinder_count(), 0U);
}

TEST(test_soa_scene, load_sphere_from_file) {
  TempSceneFile temp(
    "matte: gray 0.5 0.5 0.5\n"
    "sphere: 0.0 0.0 -5.0 1.0 gray\n"
  );

  soa::SoaScene scene;
  ASSERT_TRUE(scene.load_from_file(temp.path()));

  // Debe tener una esfera
  EXPECT_EQ(scene.sphere_count(), 1U);
  EXPECT_EQ(scene.cylinder_count(), 0U);
}

TEST(test_soa_scene, load_cylinder_from_file) {
  TempSceneFile temp(
    "matte: gray 0.5 0.5 0.5\n"
    "cylinder: 0.0 0.0 0.0 1.0 0.0 1.0 0.0 gray\n"
  );

  soa::SoaScene scene;
  ASSERT_TRUE(scene.load_from_file(temp.path()));

  // Debe tener un cilindro
  EXPECT_EQ(scene.sphere_count(), 0U);
  EXPECT_EQ(scene.cylinder_count(), 1U);
}

TEST(test_soa_scene, load_multiple_materials_and_objects) {
  TempSceneFile temp(
    "matte: red 1.0 0.0 0.0\n"
    "metal: silver 0.9 0.9 0.9 0.1\n"
    "sphere: 0.0 0.0 -5.0 1.0 red\n"
    "sphere: 3.0 0.0 -5.0 1.0 silver\n"
    "cylinder: -3.0 0.0 -5.0 0.5 0.0 1.0 0.0 red\n"
  );

  soa::SoaScene scene;
  ASSERT_TRUE(scene.load_from_file(temp.path()));

  EXPECT_EQ(scene.sphere_count(), 2U);
  EXPECT_EQ(scene.cylinder_count(), 1U);
}

TEST(test_soa_scene, hit_detects_sphere_intersection) {
  TempSceneFile temp(
    "matte: gray 0.5 0.5 0.5\n"
    "sphere: 0.0 0.0 -5.0 1.0 gray\n"
  );

  soa::SoaScene scene;
  ASSERT_TRUE(scene.load_from_file(temp.path()));

  // Rayo que golpea la esfera
  render::rayo ray{
    render::vector{0.0, 0.0,  0.0},
    render::vector{0.0, 0.0, -1.0}
  };

  auto hit = scene.hit(ray, 0.001, std::numeric_limits<double>::infinity());
  ASSERT_TRUE(hit.has_value());
  EXPECT_GT(hit->t, 0.0);
}

TEST(test_soa_scene, hit_returns_nearest_object) {
  TempSceneFile temp(
    "matte: gray 0.5 0.5 0.5\n"
    "sphere: 0.0 0.0 -2.0 0.5 gray\n"
    "sphere: 0.0 0.0 -5.0 0.5 gray\n"
  );

  soa::SoaScene scene;
  ASSERT_TRUE(scene.load_from_file(temp.path()));

  render::rayo ray{
    render::vector{0.0, 0.0,  0.0},
    render::vector{0.0, 0.0, -1.0}
  };

  auto hit = scene.hit(ray, 0.001, std::numeric_limits<double>::infinity());
  ASSERT_TRUE(hit.has_value());

  // Debe golpear la esfera más cercana (en z=-2.0)
  EXPECT_LT(hit->t, 2.0);
}

TEST(test_soa_scene, no_hit_when_ray_misses) {
  TempSceneFile temp(
    "matte: gray 0.5 0.5 0.5\n"
    "sphere: 100.0 100.0 -5.0 1.0 gray\n"
  );

  soa::SoaScene scene;
  ASSERT_TRUE(scene.load_from_file(temp.path()));

  // Rayo que no golpea nada
  render::rayo ray{
    render::vector{0.0, 0.0,  0.0},
    render::vector{0.0, 0.0, -1.0}
  };

  auto hit = scene.hit(ray, 0.001, std::numeric_limits<double>::infinity());
  EXPECT_FALSE(hit.has_value());
}

TEST(test_soa_scene, respects_t_range) {
  TempSceneFile temp(
    "matte: gray 0.5 0.5 0.5\n"
    "sphere: 0.0 0.0 -5.0 1.0 gray\n"
  );

  soa::SoaScene scene;
  ASSERT_TRUE(scene.load_from_file(temp.path()));

  render::rayo ray{
    render::vector{0.0, 0.0,  0.0},
    render::vector{0.0, 0.0, -1.0}
  };

  // Con t_max muy pequeño, no debe detectar la esfera
  auto hit1 = scene.hit(ray, 0.001, 1.0);
  EXPECT_FALSE(hit1.has_value());

  // Con t_max suficientemente grande, sí debe detectarla
  auto hit2 = scene.hit(ray, 0.001, 10.0);
  EXPECT_TRUE(hit2.has_value());
}

TEST(test_soa_scene, handles_comments_and_empty_lines) {
  TempSceneFile temp(
    "# Comentario\n"
    "\n"
    "matte: gray 0.5 0.5 0.5\n"
    "# Otro comentario\n"
    "\n"
    "sphere: 0.0 0.0 -5.0 1.0 gray\n"
  );

  soa::SoaScene scene;
  ASSERT_TRUE(scene.load_from_file(temp.path()));

  EXPECT_EQ(scene.sphere_count(), 1U);
}

TEST(test_soa_scene, fails_on_nonexistent_file) {
  soa::SoaScene scene;
  EXPECT_FALSE(scene.load_from_file("/nonexistent/path/to/file.txt"));
}

TEST(test_soa_scene, cylinder_intersection_works) {
  TempSceneFile temp(
    "matte: gray 0.5 0.5 0.5\n"
    "cylinder: 0.0 0.0 0.0 1.0 0.0 1.0 0.0 gray\n"
  );

  soa::SoaScene scene;
  ASSERT_TRUE(scene.load_from_file(temp.path()));

  // Rayo que golpea el cilindro lateralmente
  render::rayo ray{
    render::vector{-5.0, 0.5, 0.0},
    render::vector{ 1.0, 0.0, 0.0}
  };

  auto hit = scene.hit(ray, 0.001, std::numeric_limits<double>::infinity());
  EXPECT_TRUE(hit.has_value());
}

TEST(test_soa_scene, mixed_materials_work) {
  TempSceneFile temp(
    "matte: diffuse 0.8 0.2 0.2\n"
    "metal: shiny 0.9 0.9 0.9 0.0\n"
    "refractive: glass 1.5\n"
    "sphere: -2.0 0.0 -5.0 1.0 diffuse\n"
    "sphere: 0.0 0.0 -5.0 1.0 shiny\n"
    "sphere: 2.0 0.0 -5.0 1.0 glass\n"
  );

  soa::SoaScene scene;
  ASSERT_TRUE(scene.load_from_file(temp.path()));

  EXPECT_EQ(scene.sphere_count(), 3U);
}

