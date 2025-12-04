/*
 *   Define la clase SoaScene que representa una escena 3D en formato SOA.
 */

#pragma once  // Evita inclusiones múltiples

#include <memory>
#include <optional>
#include <string>
#include <unordered_map>
#include <vector>

#include "../../common/include/colision_info.hpp"
#include "../../common/include/material.hpp"
#include "../../common/include/rayo.hpp"

namespace soa {

  // Escena en formato Structure of Arrays (SoA)
  // - Geometría en arrays separados por componente
  // - Material por índice
  class SoaScene {
  public:
    SoaScene() = default;

    // Carga una escena desde fichero (formato equivalente al de AOS):
    //   matte: <name> r g b
    //   metal: <name> r g b fuzz
    //   refractive: <name> idx
    //   sphere: cx cy cz radius <material_name>
    //   cylinder: cx cy cz radius vx vy vz <material_name>
    // Devuelve true si carga con éxito.
    bool load_from_file(std::string const & filename);

    // Intersección rayo-escena: devuelve la colisión más cercana en [t_min, t_max]
    [[nodiscard]] std::optional<render::colision_info> hit(render::rayo const & ray, double t_min,
                                                           double t_max) const;

    [[nodiscard]] std::size_t sphere_count() const { return sphere_r.size(); }

    [[nodiscard]] std::size_t cylinder_count() const { return cyl_R.size(); }

  private:
    // Materiales
    std::vector<std::shared_ptr<render::material>> materials;
    std::unordered_map<std::string, std::size_t> mat_index;  // nombre -> índice en materials_

    // Esferas (SoA)
    std::vector<double> sphere_cx;
    std::vector<double> sphere_cy;
    std::vector<double> sphere_cz;
    std::vector<double> sphere_r;
    std::vector<std::size_t> sphere_mat;  // índice en materials_

    // Cilindros (SoA)
    std::vector<double> cyl_cx;
    std::vector<double> cyl_cy;
    std::vector<double> cyl_cz;
    std::vector<double> cyl_ex;         // eje normalizado
    std::vector<double> cyl_ey;
    std::vector<double> cyl_ez;
    std::vector<double> cyl_R;         // radio
    std::vector<double> cyl_h;         // altura
    std::vector<std::size_t> cyl_mat;  // índice en materials_

    // Utilidades de parseo
    static bool is_comment_or_empty(std::string const & line);
    static std::string trim(std::string const & s);

    // Intersecciones primitivas
    [[nodiscard]] std::optional<render::colision_info> hit_spheres(render::rayo const & ray,
                                                                   double t_min,
                                                                   double t_max) const;

    [[nodiscard]] std::optional<render::colision_info> hit_cylinders(render::rayo const & ray,
                                                                     double t_min,
                                                                     double t_max) const;
  };

}  // namespace soa
