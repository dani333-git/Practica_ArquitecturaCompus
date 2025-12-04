/*
 * Implementación de la clase esfera que representa una esfera en la escena.
 */

#include "esfera.hpp"
#include <cmath>     // Librería matemática para funciones como sqrt
#include <optional>  // Para std::optional

namespace render {

  std::optional<colision_info> esfera::hit(rayo const & ray, double t_min, double t_max) const {
    // Calcula el vector rc = Or - C (origen del rayo - centro de la esfera)
    vector ray_center_vec = ray.origen() - c;
    double ray_dir_dot    = ray.direccion().dot(ray.direccion());
    double ray_center_dot = ray_center_vec.dot(ray.direccion());
    double quad_c         = ray_center_vec.dot(ray_center_vec) - (r * r);

    // Calcula el discriminante para determinar si hay intersección
    double discriminant = (ray_center_dot * ray_center_dot) - (ray_dir_dot * quad_c);
    if (discriminant < 0) {
      return std::nullopt;  // No hay intersección
    }

    // si el discriminante es = 0 hay un unico punto de intersección y si es < 0 hay dos puntos
    double sqrt_discriminant = std::sqrt(discriminant);

    // Se calculan las dos posibles soluciones de una ecuación cuadrática
    // Se elige primero la intersección más cercana al origen del rayo
    double root = (-ray_center_dot - sqrt_discriminant) / ray_dir_dot;
    if (root < t_min or root > t_max) {
      root = (-ray_center_dot + sqrt_discriminant) / ray_dir_dot;
      if (root < t_min or root > t_max) {
        return std::nullopt;  // No hay intersección en el rango dado
      }
    }

    // En caso de localizarse un punto de intersección, se calcula la información de colisión
    vector intersection_point = ray.at(root);
    vector outward_normal     = (intersection_point - c) / r;

    colision_info info{// Información de colisión
                       .t            = root,
                       .punto        = intersection_point,
                       .normal       = outward_normal,
                       .cara_frontal = false,
                       .mat          = mat_};
    info.set_cara_normal(ray, outward_normal);
    return info;
  }

}  // namespace render
