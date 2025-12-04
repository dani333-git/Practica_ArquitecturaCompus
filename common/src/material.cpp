/*
 *   Implementación de las clases de materiales: Matte, Metal y Refractive
 **/

#include "material.hpp"
#include <cmath>
#include <random>

namespace render {

  // Implementación de Matte (Material mate con reflexión difusa)

  // Genera un vector aleatorio dentro de una esfera unitaria
  // Se usa para simular reflexión difusa (lambertiana)
  vector matte::random_in_unit_sphere() {
    static std::random_device rand_dev;
    static std::mt19937 rand_gen(rand_dev());
    static std::uniform_real_distribution<> rand_dis(-1.0, 1.0);
    while (true) {
      vector rand_vec(rand_dis(rand_gen), rand_dis(rand_gen), rand_dis(rand_gen));
      if (rand_vec.dot(rand_vec) < 1.0) {
        return rand_vec;
      }
    }
  }

  // Implementa reflexión difusa aleatoria
  std::optional<scatter_result> matte::scatter([[maybe_unused]] rayo const & rayo_entrante,
                                               colision_info const & colision) const {
    // Paso 1: Genera direccion de reflexion dr
    // Calcula dirección de dispersión: normal + vector aleatorio en esfera unitaria
    // Esto crea una reflexión difusa (lambertiana)
    vector direccion_dispersada = colision.normal + random_in_unit_sphere().normalized();

    // Protección contra vectores nulos (si el vector aleatorio es opuesto a la normal)
    // Esto significa que la dirección dispersada es casi cero
    constexpr double kEpsilon = 1e-8;
    if (std::abs(direccion_dispersada.get_x()) < kEpsilon and
        std::abs(direccion_dispersada.get_y()) < kEpsilon and
        std::abs(direccion_dispersada.get_z()) < kEpsilon)
    {
      direccion_dispersada = colision.normal;
    }

    // Crea el nuevo rayo dispersado desde el punto de colisión
    // Origen Or = colision.punto
    // Dirección Dr = direccion_dispersada
    rayo dispersado(colision.punto, direccion_dispersada);

    // Retorna el resultado: color de atenuación y rayo dispersado
    return scatter_result{
      .atenuacion      = albedo_,    // Cuánta luz refleja el material. Reflectancia (Rx,Ry,Rz)
      .rayo_dispersado = dispersado  // Nuevo rayo después de la reflexión. Nuevo rayo (Or, Dr)
    };
  }

  // Implementación de Metal (Material metálico con reflexión especular)
  
  // Calcula la reflexión especular de un vector respecto a una normal
  // Fórmula: r = v - 2(v·n)n
  vector metal::reflect(vector const & v, vector const & n) {
  constexpr double kTwo = 2.0;
  return v - kTwo * v.dot(n) * n;
  }

  // Genera un vector aleatorio dentro de una esfera unitaria
  vector metal::random_in_unit_sphere() {
    static std::random_device rand_dev;
    static std::mt19937 rand_gen(rand_dev());
    static std::uniform_real_distribution<> rand_dis(-1.0, 1.0);
    while (true) {
      vector rand_vec(rand_dis(rand_gen), rand_dis(rand_gen), rand_dis(rand_gen));
      if (rand_vec.dot(rand_vec) < 1.0) {
        return rand_vec;
      }
    }
  }

  // Implementa reflexión especular con difusión opcional
  std::optional<scatter_result> metal::scatter(rayo const & rayo_entrante,
                                               colision_info const & colision) const {
    // Calcula la dirección reflejada perfecta
    vector reflejado = reflect(rayo_entrante.direccion(), colision.normal);

    // Añade difusión (fuzziness) si está configurada
    // Esto hace que la reflexión no sea perfecta (espejo difuso)
    vector direccion_final = reflejado + fuzz_ * random_in_unit_sphere();

    // Crea el rayo dispersado
    rayo dispersado(colision.punto, direccion_final);

    // Retorna el resultado con la atenuación del color del metal
    return scatter_result{.atenuacion = albedo_, .rayo_dispersado = dispersado};
  }

  // Implementación de Refractive (Material refractivo usando ley de Snell)

  // Calcula la reflexión especular
  vector refractive::reflect(vector const & v, vector const & n) {
  constexpr double kTwo = 2.0;
  return v - kTwo * v.dot(n) * n;
  }

  // Implementa la ley de Snell para calcular el vector refractado
  // n1 * sen(θ1) = n2 * sen(θ2)
  std::optional<vector> refractive::refract(vector const & uv, vector const & n,
                                            double etai_over_etat) {
    // Calcula el coseno del ángulo de incidencia
  double cos_theta = std::min((-uv).dot(n), 1.0);
  double sin_theta = std::sqrt(1.0 - (cos_theta * cos_theta));

    // Verifica si hay reflexión total interna
    // Ocurre cuando el rayo no puede refractarse (ángulo crítico superado)
    if (etai_over_etat * sin_theta > 1.0) {
      return std::nullopt;  // No hay refracción posible
    }

    // Calcula las componentes del vector refractado
    // Componente perpendicular a la normal
    vector r_out_perp = etai_over_etat * (uv + cos_theta * n);
    // Componente paralela a la normal
    vector r_out_parallel = -std::sqrt(std::abs(1.0 - r_out_perp.dot(r_out_perp))) * n;

    // Vector refractado final
    return r_out_perp + r_out_parallel;
  }

  // Aproximación de Schlick para la reflectancia de Fresnel
  // Calcula la probabilidad de reflexión vs refracción según el ángulo
  // Cuando miras un lago en ángulo recto, ves el fondo (refracción)
  // Cuando lo miras desde un ángulo rasante, ves reflejos (reflexión)
  double refractive::reflectance(double cosine, double ref_idx) {
    // Aproximación de Schlick: R(θ) = R0 + (1 - R0)(1 - cos θ)^5
  constexpr double kFive = 5.0;
  double reflectance_base = (1.0 - ref_idx) / (1.0 + ref_idx);
  reflectance_base        = reflectance_base * reflectance_base;
  return reflectance_base + (1.0 - reflectance_base) * std::pow(1.0 - cosine, kFive);
  }

  // Genera un número aleatorio entre 0 y 1
  double refractive::random_double() {
  static std::random_device rand_dev;
  static std::mt19937 rand_gen(rand_dev());
  static std::uniform_real_distribution<> rand_dis(0.0, 1.0);
  return rand_dis(rand_gen);
  }

  // Implementa refracción con reflexión de Fresnel
  std::optional<scatter_result> refractive::scatter(rayo const & rayo_entrante,
                                                    colision_info const & colision) const {
    // Los materiales refractivos no atenúan el color (vidrio transparente)
    vector atenuacion(1.0, 1.0, 1.0);

    // Determina la razón de índices de refracción según si entramos o salimos del material
    // Si el rayo viene de fuera (aire, n≈1.0) hacia el material (vidrio, n≈1.5): razón = 1/1.5
    // Si el rayo sale del material al aire: razón = 1.5/1
    double refraction_ratio = colision.cara_frontal ? (1.0 / ir_) : ir_;

    // Normaliza la dirección del rayo entrante
    vector direccion_unitaria = rayo_entrante.direccion().normalized();

    // Calcula el ángulo de incidencia
    double cos_theta = std::min((-direccion_unitaria).dot(colision.normal), 1.0);
    double sin_theta = std::sqrt(1.0 - cos_theta * cos_theta);

    // Determina si debe haber reflexión total interna o refracción
    bool no_puede_refractar = refraction_ratio * sin_theta > 1.0;

    vector direccion{0.0, 0.0, 0.0};

    // Si no puede refractar O la reflectancia de Fresnel indica reflexión
    if (no_puede_refractar or reflectance(cos_theta, refraction_ratio) > random_double()) {
      // Reflexión (como un espejo)
      direccion = reflect(direccion_unitaria, colision.normal);
    } else {
      // Refracción (el rayo atraviesa el material)
      auto refractado = refract(direccion_unitaria, colision.normal, refraction_ratio);
      direccion       = refractado.value();  // Sabemos que existe porque chequeamos antes
    }

    // Crea el rayo dispersado
    rayo dispersado(colision.punto, direccion);

    return scatter_result{.atenuacion = atenuacion, .rayo_dispersado = dispersado};
  }

}  // namespace render
