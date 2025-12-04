/*
 * Implementación de la clase cilindro que representa un cilindro en la escena.
 **/

#include "cilindro.hpp"
#include <cmath>

namespace render {

  // Método que calcula si un rayo intersecta con el cilindro y devuelve información de la colisión
  // ray: el rayo que queremos probar
  // t_min, t_max: rango válido de parámetros t donde buscamos intersecciones
  // Devuelve un optional con colision_info si hay intersección, o nullopt si no la hay
  std::optional<colision_info> cilindro::hit(rayo const & ray, double t_min, double t_max) const {

    // Inicializa la mejor colisión como vacía (sin colisión encontrada aún)
    std::optional<colision_info> mejor_colision = std::nullopt;
    // Valor t de la intersección más cercana encontrada hasta ahora
    // Inicialmente es t_max para que cualquier intersección válida la reemplace
    double t_cercano =
        t_max;  // Valor t más cercano encontrado hasta ahora (inicialmente el máximo permitido)

    // INTERSECCIÓN CON SUPERFICIE LATERAL DEL CILINDRO:
    // Calculamos la ecuacion cuadrática que resulta de intersectar el rayo con el cilindro lateral
    vector ray_center_vec = ray.origen() - c;  // Vector desde el centro del cilindro al origen del rayo
    vector ray_dir_vec = ray.direccion();      // Dirección del rayo

    // PROYECCIÓN PERPENDICULAR AL EJE DEL CILINDRO:
    // Para encontrar intersección con superficie lateral, proyectamos todo al plano perpendicular

    // Componente de la dirección del rayo perpendicular al eje del cilindro
    vector ray_dir_perp = ray_dir_vec - (ray_dir_vec.dot(e)) * e;
    // La componente perpendicular del vector desde el centro del cilindro al origen del rayo
    vector ray_center_perp = ray_center_vec - (ray_center_vec.dot(e)) * e;

    // COEFICIENTES DE LA ECUACIÓN CUADRÁTICA:
    // La intersección con cilindro infinito da ecuación At² + Bt + C = 0
    constexpr double kTwo = 2.0;                                           // Constante para evitar recalcular 2 veces
    double quad_A = ray_dir_perp.dot(ray_dir_perp);                 // Coeficiente A = |D_perp|^2
    double quad_B = kTwo * ray_dir_perp.dot(ray_center_perp);       // Coeficiente B = 2 * D_perp · OC_perp
    double quad_C = ray_center_perp.dot(ray_center_perp) - (R * R); // Coeficiente C = |OC_perp|^2 - R^2

    // RESOLUCIÓN DE LA ECUACIÓN CUADRÁTICA:
    // Calcula el discriminante B² - 4AC. Si es negativo, no hay intersección.
    double discriminant = (quad_B * quad_B) - (4.0 * quad_A * quad_C);
    if (discriminant >= 0) {
      double sqrt_discriminant = std::sqrt(discriminant);
      // Prueba ambas soluciones de la ecuación cuadrática (-B ± √discriminant) / (2A)
      for (int sign_val : {-1, 1}) {
        double root = (-quad_B + sign_val * sqrt_discriminant) / (kTwo * quad_A);
        // Verifica que la intersección esté en el rango válido de t
        if (root >= t_min and root <= t_max) {
          vector intersection_point = ray.at(root);

          // VERIFICACIÓN DE LÍMITES DE ALTURA:
          // Calcula qué tan alto/bajo está el punto respecto al centro del cilindro
          double projection = (intersection_point - c).dot(e);
          constexpr double kHalf = 0.5;     // Constante para dividir altura entre 2
          double half_height = h * kHalf;   // Mitad de la altura del cilindro

          // Verifica si el punto de intersección está dentro de los límites de altura del cilindro
          if (projection >= -half_height and projection <= half_height) {
            // Si esta intersección es más cercana que las anteriores, la consideramos la mejor hasta ahora
            if (root < t_cercano) {
              // Calcula la normal hacia afuera en la superficie lateral del cilindro
              vector outward_normal = (intersection_point - c) - ((intersection_point - c).dot(e)) * e;
              colision_info collision_info{
                .t            = root,
                .punto        = intersection_point,
                .normal       = outward_normal,
                .cara_frontal = false,
                .mat          = mat_
              };
              // set_cara_normal ajusta la normal según si el rayo viene de afuera o adentro
              collision_info.set_cara_normal(ray, outward_normal);
              mejor_colision = collision_info;
              t_cercano      = root;    // Actualiza el t más cercano encontrado
            }
          }
        }
      }
    }

    // INTERSECCIÓN CON LAS BASES DEL CILINDRO 
    // Las bases son círculos en los extremos superior e inferior
    // Base inferior está en: centro - (altura/2) * eje
    // Base superior está en: centro + (altura/2) * eje
    constexpr double kHalf = 0.5;
    double half_height = h * kHalf;
    // Itera sobre las 2 bases (0=inferior, 1=superior)
    for (int base_idx = 0; base_idx < 2; ++base_idx) {
      // Calcula el centro de la base actual
      vector base_center = c + ((base_idx == 0) ? -half_height : half_height) * e;
      // denom es la compoenente del rayo en la dirección del eje del cilindro
      // Si es cercano a cero, el rayo es paralelo a la base y no hay intersección
      double denom = ray_dir_vec.dot(e);
      constexpr double kEpsilon = 1e-8;   // Umbral para evitar divisiones por cero

      if (std::abs(denom) > kEpsilon) {
        // Calcula el parámetro t donde el rayo intersecta el plano de la base
        double param_t = (base_center - ray.origen()).dot(e) / denom;

        // Verifica si la intersección está en el rango válido de t y es la más cercana
        if (param_t >= t_min and param_t <= t_max and param_t < t_cercano) {
          vector intersection_point = ray.at(param_t);
          // Verifica si el punto de intersección está dentro del radio de la base
          vector diff_vec = intersection_point - base_center;
          double dist_sq = diff_vec.dot(diff_vec);
          
          // Si la distancia al centro es menor que el radio al cuadrado, es una intersección válida
          if (dist_sq <= R * R) {
            // la normal apunta hacia afuera del cilindro, -e para la base inferior, +e para la superior
            vector outward_normal = (base_idx == 0) ? -e : e;
            colision_info collision_info{
              .t            = param_t,
              .punto        = intersection_point,
              .normal       = outward_normal,
              .cara_frontal = false,
              .mat          = mat_
            };
            // Ajusta la normal según la dirección del rayo
            collision_info.set_cara_normal(ray, outward_normal);
            mejor_colision = collision_info;
            t_cercano      = param_t;
          }
        }
      }
    }

    // Retorna la mejor colisión encontrada (puede ser nullopt si no hay ninguna)
    return mejor_colision;
  }

}  // namespace render
