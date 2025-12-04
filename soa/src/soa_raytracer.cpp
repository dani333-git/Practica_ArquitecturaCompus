// Implementación de las funciones de ray tracing usadas por la versión SOA
#include "../include/soa_raytracer.hpp"

#include <limits>

namespace render {

  /*
   * Calcula el color de fondo para un rayo dado
   * Normalizamos la direccion del rayo y usamos su componente Y para interpolar
   * entre dark_color y light_color
   */

  render::vector background(render::rayo const & r, render::vector const & light_color,
                            render::vector const & dark_color) {
    // Normalizamos la direccion y usamos su componente Y para interpolar
    render::vector unit_dir = r.direccion().normalized();
    double t                = 0.5 * (unit_dir.get_y() + 1.0);
    // Cuando t=0.0 devuelve light_color, cuando t=1.0 devuelve dark_color
    return (1.0 - t) * light_color + t * dark_color;
  }

  /*
   * Multiplica componente a componente la atenuación con el color entrante
   * Es la forma simple en que un material colorea la luz que lo atraviesa
   */
  render::vector apply_attenuation(render::vector const & attenuation,
                                   render::vector const & incoming) {
    return render::vector{attenuation.get_x() * incoming.get_x(),
                          attenuation.get_y() * incoming.get_y(),
                          attenuation.get_z() * incoming.get_z()};
  }

  /*
   * Llama recursivamente a ray_color para obtener el color producido por el rayo dispersado
   * Recibe 'depth' y decrementa en 1 para evitar loops infinitos
   */
  render::vector compute_incoming_color(render::rayo const & scattered_ray,
                                        soa::SoaScene const & world, int depth,
                                        render::vector const & light_color,
                                        render::vector const & dark_color) {
    return ray_color(scattered_ray, world, depth - 1, light_color, dark_color);
  }

  /*
   * Procesa la interacción entre un rayo y una superficie definifa en 'hit'
   * Pregunta al material cómo dispersa/absorbe el rayo
   * Si el material no devuelve scatter(absorbe todo) devuelve negro
   * Si devuelve scatter, calcula el color entrante y aplica atenuación
   * 'world' se pasa por referencia constante para que el material pueda llamar a ray_color sobre el
   * mundo sin modificarlo
   */
  render::vector process_surface_interaction(render::rayo const & r,
                                             render::colision_info const & hit,
                                             soa::SoaScene const & world, int depth,
                                             render::vector const & light_color,
                                             render::vector const & dark_color) {
    using namespace render;
    // El material decide si hay scatter y que rayo dispersa
    auto scatter_opt = hit.mat->scatter(r, hit);
    if (!scatter_opt.has_value()) {
      // El material absorbio el rayo, devuelve negro
      return vector{0.0, 0.0, 0.0};
    }

    // Si hay scatter, obtenemos el rayo dispersado y la atenuación
    auto const & scatter_result = scatter_opt.value();
    // Calculamos recursivamente el color entrante
    render::vector incoming = compute_incoming_color(scatter_result.rayo_dispersado, world, depth,
                                                     light_color, dark_color);
    // Aplicamos la atenuación del material al color entrante
    return apply_attenuation(scatter_result.atenuacion, incoming);
  }

  /*
   * Calcula el color que aporta un rayo 'r' al ser lanzado en la escena 'world'
   * Controla la profundidad máxima de recursión con 'depth' para evitar loops infinitos
   * Pregunta al mundo por la primera intersección válida en el rango [t_min, t_max]
   * Si no hay intersección, devuelve el color de fondo
   * Si hay intersección, procesa la interacción con la superficie
   */
  render::vector ray_color(render::rayo const & r, soa::SoaScene const & world, int depth,
                           render::vector const & light_color, render::vector const & dark_color) {
    using namespace render;

    // Caso base de la recursión si depth <= 0, devolvemos negro
    if (depth <= 0) {
      return vector{0.0, 0.0, 0.0};
    }

    // Definimos un rango t para evitar auto-intersecciones y permitir rayos infinitos
    double const t_min = 0.001;
    double const t_max = std::numeric_limits<double>::infinity();
    // Pedimos al mundo la primera intersección del rayo
    auto hit = world.hit(r, t_min, t_max);
    if (!hit.has_value()) {
      // No hay intersección, devolvemos el color de fondo
      return background(r, light_color, dark_color);
    }

    // Si hay intersección, procesamos la interacción con la superficie
    return process_surface_interaction(r, *hit, world, depth, light_color, dark_color);
  }

}  // namespace render
