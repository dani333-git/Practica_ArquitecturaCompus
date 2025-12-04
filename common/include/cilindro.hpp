/**
 * Define la clase cilindro que representa un cilindro en la escena.
 **/

#ifndef RENDER_CILINDRO_HPP
#define RENDER_CILINDRO_HPP

#include "colision_info.hpp"  // Incluimos el archivo de cabecera colision_info
#include "objeto.hpp"         // Incluimos el archivo de cabecera objeto.hpp
#include "rayo.hpp"           // Incluimos el archivo de cabecera rayo.hpp
#include "vector.hpp"         // Incluimos el archivo de cabecera vector.hpp
#include <memory>             // Para usar std::shared_ptr
#include <optional>  // Librería que permite devolver un valor que puede o no estar presente
#include <utility>   // Para std::move

namespace render {

  // Declaración adelantada
  class material;

  class cilindro : public objeto {
  public:
    // Constructor que recibe el centro del cilindro como render::vector, el eje como
    // render::vector, el radio como double, la altura como double, y el material
    cilindro(vector const & centro, vector const & eje, double radio, double altura,
             std::shared_ptr<material> mat)
        : c{centro}, e{eje.normalized()}, R{radio}, h{altura}, mat_{std::move(mat)} { }

    // Determina si un rayo intersecta con el cilindro
    // Si hay intersección, llena la estructura colision_info con los detalles de la colisión
    // rayo: el rayo a testear
    // t_min, t_max: rango de valores lambda a considerar para la intersección
    // std::optional: Devuelve std::nullopt si no hay intersección en el rango dado o una
    // colision_info si la hay hit: función que calcula si un rayo intersecta con el cilindro
    [[nodiscard]] std::optional<colision_info> hit(rayo const & ray, double t_min,
                                                   double t_max) const override;

  private:
    vector c;                        // Centro del cilindro
    vector e;                        // Eje del cilindro
    double R;                        // Radio del cilindro
    double h;                        // Altura del cilindro
    std::shared_ptr<material> mat_;  // Material del cilindro
  };

}  // namespace render
#endif
