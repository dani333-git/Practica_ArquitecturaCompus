/*
 * Define la interfaz abstracta para objetos que pueden ser golpeados por rayos.
 * Todas las formas geométricas (esfera, cilindro, etc.) heredan de esta clase.
 **/

#ifndef RENDER_OBJETO_HPP
#define RENDER_OBJETO_HPP

#include "colision_info.hpp"
#include "rayo.hpp"
#include <optional>

namespace render {

  // Clase base abstracta para objetos 3D que pueden intersectar con rayos
  class objeto {
  public:
    virtual ~objeto() = default;  // Destructor virtual para polimorfismo

    // Constructores de copia y movimiento por defecto
    objeto()                               = default;  // Constructor por defecto
    objeto(objeto const &)                 = default;  // Constructor de copia
    objeto(objeto &&) noexcept             = default;  // Constructor de movimiento
    objeto & operator=(objeto const &)     = default;  // Operador de asignación por copia
    objeto & operator=(objeto &&) noexcept = default;  // Operador de asignación por movimiento

    // Método virtual puro que calcula si un rayo intersecta con el objeto
    // @param ray: el rayo a testear
    // @param t_min, t_max: rango de valores t válidos para la intersección
    // @return std::optional con la información de colisión, o nullopt si no hay intersección
    [[nodiscard]] virtual std::optional<colision_info> hit(rayo const & ray, double t_min,
                                                           double t_max) const = 0;
  };

}  // namespace render

#endif
