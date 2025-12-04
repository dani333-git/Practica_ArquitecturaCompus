/*
 *   Implementa la clase SoaScene que representa una escena 3D en formato SOA.
 */
#include "../include/soa_scene.hpp"

#include <cmath>
#include <fstream>
#include <iostream>
#include <map>
#include <sstream>

namespace soa {

  namespace {

    inline double dot(render::vector const & a, render::vector const & b) {
      return a.dot(b);
    }

  }  // namespace

  bool SoaScene::is_comment_or_empty(std::string const & line) {
    for (char ch : line) {
      if (ch == '#') {
        return true;
      }
      if (ch != ' ' and ch != '\t' and ch != '\r' and ch != '\n') {
        return false;
      }
    }
    return true;  // solo espacios/vacío
  }

  std::string SoaScene::trim(std::string const & s) {
    char const * ws = " \t\r\n";
    auto start      = s.find_first_not_of(ws);
    if (start == std::string::npos) {
      return std::string{};
    }
    auto end = s.find_last_not_of(ws);
    return s.substr(start, end - start + 1);
  }

  bool SoaScene::load_from_file(std::string const & filename) {
    std::ifstream file(filename);
    if (!file.is_open()) {
      std::cerr << "Error: No se pudo abrir el archivo de escena: " << filename << "\n";
      return false;
    }

    // Materiales temporales por nombre
    std::map<std::string, std::size_t> name_to_mat_idx;

    std::string line;
    int line_number = 0;

    while (std::getline(file, line)) {
      ++line_number;
      if (is_comment_or_empty(line)) {
        continue;
      }

      std::istringstream iss(line);
      std::string tag;
      iss >> tag;
      if (tag.empty()) {
        continue;
      }

      if (tag == "matte:") {
        std::string name;
        double r = 0.0, g = 0.0, b = 0.0;
        if (!(iss >> name >> r >> g >> b)) {
          std::cerr << "Error línea " << line_number << ": formato inválido para matte\n";
          return false;
        }
        if (r < 0.0 or r > 1.0 or g < 0.0 or g > 1.0 or b < 0.0 or b > 1.0) {
          std::cerr << "Error línea " << line_number << ": reflectancia fuera de rango [0,1]\n";
          return false;
        }
        auto idx = materials.size();
        materials.push_back(std::make_shared<render::matte>(render::vector{r, g, b}));
        name_to_mat_idx[name] = idx;

      } else if (tag == "metal:") {
        std::string name;
        double r = 0.0, g = 0.0, b = 0.0, fuzz = 0.0;
        if (!(iss >> name >> r >> g >> b >> fuzz)) {
          std::cerr << "Error línea " << line_number << ": formato inválido para metal\n";
          return false;
        }
        if (r < 0.0 or r > 1.0 or g < 0.0 or g > 1.0 or b < 0.0 or b > 1.0) {
          std::cerr << "Error línea " << line_number << ": reflectancia fuera de rango [0,1]\n";
          return false;
        }
        auto idx = materials.size();
        materials.push_back(std::make_shared<render::metal>(render::vector{r, g, b}, fuzz));
        name_to_mat_idx[name] = idx;

      } else if (tag == "refractive:") {
        std::string name;
        double ir = 0.0;
        if (!(iss >> name >> ir)) {
          std::cerr << "Error línea " << line_number << ": formato inválido para refractive\n";
          return false;
        }
        auto idx = materials.size();
        materials.push_back(std::make_shared<render::refractive>(ir));
        name_to_mat_idx[name] = idx;

      } else if (tag == "sphere:") {
        double cx = 0.0, cy = 0.0, cz = 0.0, radius = 0.0;
        std::string matname;
        if (!(iss >> cx >> cy >> cz >> radius >> matname)) {
          std::cerr << "Error línea " << line_number << ": formato inválido para sphere\n";
          return false;
        }
        if (radius <= 0.0) {
          std::cerr << "Error línea " << line_number << ": radio inválido (debe ser > 0)\n";
          return false;
        }
        auto it = name_to_mat_idx.find(matname);
        if (it == name_to_mat_idx.end()) {
          std::cerr << "Error línea " << line_number << ": material '" << matname
                    << "' no definido\n";
          return false;
        }
        sphere_cx.push_back(cx);
        sphere_cy.push_back(cy);
        sphere_cz.push_back(cz);
        sphere_r.push_back(radius);
        sphere_mat.push_back(it->second);

      } else if (tag == "cylinder:") {
        double cx = 0.0, cy = 0.0, cz = 0.0;
        double radius = 0.0;
        double vx = 0.0, vy = 0.0, vz = 0.0;
        std::string matname;
        if (!(iss >> cx >> cy >> cz >> radius >> vx >> vy >> vz >> matname)) {
          std::cerr << "Error línea " << line_number << ": formato inválido para cylinder\n";
          return false;
        }
        if (radius <= 0.0) {
          std::cerr << "Error línea " << line_number << ": radio inválido (debe ser > 0)\n";
          return false;
        }
        auto it = name_to_mat_idx.find(matname);
        if (it == name_to_mat_idx.end()) {
          std::cerr << "Error línea " << line_number << ": material '" << matname
                    << "' no definido\n";
          return false;
        }
        render::vector eje{vx, vy, vz};
        double altura    = eje.magnitude();
        render::vector e = (altura > 0.0) ? eje / altura : render::vector{0.0, 1.0, 0.0};

        cyl_cx.push_back(cx);
        cyl_cy.push_back(cy);
        cyl_cz.push_back(cz);
        cyl_ex.push_back(e.get_x());
        cyl_ey.push_back(e.get_y());
        cyl_ez.push_back(e.get_z());
        cyl_R.push_back(radius);
        cyl_h.push_back(altura);
        cyl_mat.push_back(it->second);

      } else {
        std::cerr << "Error línea " << line_number << ": tipo desconocido '" << tag << "'\n";
        return false;
      }
    }

    // persistir índice materiales
    mat_index.clear();
    for (auto const & kv : name_to_mat_idx) {
      mat_index.insert(kv);
    }

    return true;
  }

  std::optional<render::colision_info> SoaScene::hit_spheres(render::rayo const & ray, double t_min,
                                                             double t_max) const {
    std::optional<render::colision_info> best = std::nullopt;
    double t_near                             = t_max;

    render::vector const ro = ray.origen();
    render::vector const rd = ray.direccion();

    for (std::size_t i = 0; i < sphere_r.size(); ++i) {
      render::vector c{sphere_cx[i], sphere_cy[i], sphere_cz[i]};
      double r = sphere_r[i];

      render::vector rc = ro - c;
      double a          = dot(rd, rd);
      double b          = 2.0 * dot(rc, rd);
      double cterm      = dot(rc, rc) - r * r;

      double disc = b * b - 4.0 * a * cterm;
      if (disc < 0.0) {
        continue;
      }
      double sdisc = std::sqrt(disc);

      // intentar la raíz menor primero
      for (int s = -1; s <= 1; s += 2) {
        double root = (-b + static_cast<double>(s) * sdisc) / (2.0 * a);
        if (root < t_min or root > t_near) {
          continue;
        }

        render::vector p              = ray.at(root);
        render::vector outward_normal = (p - c) / r;

        render::colision_info rec{.t            = root,
                                  .punto        = p,
                                  .normal       = outward_normal,
                                  .cara_frontal = false,
                                  .mat          = materials[sphere_mat[i]]};
        rec.set_cara_normal(ray, outward_normal);

        best   = rec;
        t_near = root;
      }
    }

    return best;
  }

  std::optional<render::colision_info> SoaScene::hit_cylinders(render::rayo const & ray,
                                                               double t_min, double t_max) const {
    std::optional<render::colision_info> best = std::nullopt;
    double t_near                             = t_max;

    render::vector const ro = ray.origen();
    render::vector const rd = ray.direccion();

    for (std::size_t i = 0; i < cyl_R.size(); ++i) {
      render::vector c{cyl_cx[i], cyl_cy[i], cyl_cz[i]};
      render::vector e{cyl_ex[i], cyl_ey[i], cyl_ez[i]};
      double R = cyl_R[i];
      double h = cyl_h[i];

      // lateral
      render::vector rc      = ro - c;
      render::vector d_perp  = rd - dot(rd, e) * e;
      render::vector rc_perp = rc - dot(rc, e) * e;

      double A    = dot(d_perp, d_perp);
      double B    = 2.0 * dot(d_perp, rc_perp);
      double C    = dot(rc_perp, rc_perp) - R * R;
      double disc = B * B - 4.0 * A * C;

      if (disc >= 0.0 and A > 0.0) {
        double sdisc = std::sqrt(disc);
        for (int s = -1; s <= 1; s += 2) {
          double root = (-B + static_cast<double>(s) * sdisc) / (2.0 * A);
          if (root >= t_min and root <= t_near) {
            render::vector p   = ray.at(root);
            double proy        = dot(p - c, e);
            double half_h      = 0.5 * h;
            bool dentro_altura = (proy >= -half_h and proy <= half_h);
            if (dentro_altura) {
              render::vector outward = (p - c) - dot(p - c, e) * e;
              // NOTE: No normalizar la normal lateral para cilindros aquí.
              // El código anterior dividía por R (outward = outward / R), lo que causaba
              // manchas negras en materiales refractivos y sombreado incorrecto.

              render::colision_info rec{.t            = root,
                                        .punto        = p,
                                        .normal       = outward,
                                        .cara_frontal = false,
                                        .mat          = materials[cyl_mat[i]]};
              rec.set_cara_normal(ray, outward);

              best   = rec;
              t_near = root;
            }
          }
        }
      }

      // bases
      double half_h = 0.5 * h;
      for (int base = 0; base < 2; ++base) {
        render::vector centro_base = c + ((base == 0) ? -half_h : half_h) * e;
        double denom               = dot(rd, e);
        if (std::abs(denom) <= 1e-8) {
          continue;
        }
        double t = dot(centro_base - ro, e) / denom;
        if (t < t_min or t > t_near) {
          continue;
        }

        render::vector p    = ray.at(t);
        render::vector diff = p - centro_base;
        if (dot(diff, diff) <= R * R) {
          render::vector outward = (base == 0) ? -e : e;
          render::colision_info rec{.t            = t,
                                    .punto        = p,
                                    .normal       = outward,
                                    .cara_frontal = false,
                                    .mat          = materials[cyl_mat[i]]};
          rec.set_cara_normal(ray, outward);
          best   = rec;
          t_near = t;
        }
      }
    }

    return best;
  }

  std::optional<render::colision_info> SoaScene::hit(render::rayo const & ray, double t_min,
                                                     double t_max) const {
    auto best          = hit_spheres(ray, t_min, t_max);
    double current_max = t_max;
    if (best.has_value()) {
      current_max = best->t;
    }

    auto other = hit_cylinders(ray, t_min, current_max);
    if (other.has_value()) {
      return other;
    }
    return best;
  }

}  // namespace soa
