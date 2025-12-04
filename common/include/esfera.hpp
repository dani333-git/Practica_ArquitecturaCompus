/*
* Define la clase esfera que representa una esfera en la escena.
*/

#ifndef RENDER_ESFERA_HPP
#define RENDER_ESFERA_HPP

#include "colision_info.hpp"  // Incluimos el archivo de cabecera colision_info
#include "objeto.hpp"         // Incluimos el archivo de cabecera objeto.hpp
#include "rayo.hpp"           // Incluimos el archivo de cabecera rayo.hpp
#include "vector.hpp"         // Incluimos el archivo de cabecera vector.hpp
#include <memory>             // Para usar std::shared_ptr
#include <optional>           // Librería que permite devolver un valor que puede o no estar presente
#include <utility>            // Para std::move

namespace render {

  // Declaración adelantada
  class material;

  // Representa una esfera 3D
  // Ecuacion de intersección de la esfera: || C - P(λ) ||² = r² donde p(λ) = Or + drλ

  class esfera : public objeto {
  public:
    // Constructor que recibe el centro de la esfera como render::vector, el radio como double, y el
    // material
    esfera(vector const & centro, double radio, std::shared_ptr<material> mat)
        : c{centro}, r{radio}, mat_{std::move(mat)} {
    }  // Usa una lista de inicialización para asignar los valores a los atributos privados c, r y
       // mat_

    // Determina si un rayo intersecta con la esfera
    // Si hay intersección, llena la estructura colision_info con los detalles de la colisión
    // rayo: el rayo a testear
    // t_min, t_max: rango de valores lambda a considerar para la intersección
    // std::optional: Devuelve std::nullopt si no hay intersección en el rango dado o una
    // colision_info si la hay hit: función que calcula si un rayo intersecta con la esfera
    [[nodiscard]] std::optional<colision_info> hit(rayo const & ray, double t_min,
                                                   double t_max) const override;

    // Metodo que devuelve el centro de la esfera
    [[nodiscard]] vector const & centro() const { return c; }

    // Metodo que devuelve el radio de la esfera
    [[nodiscard]] double radio() const { return r; }

    // Atributos internos de la esfera
  private:
    vector c;                        // Centro de la esfera
    double r;                        // Radio de la esfera
    std::shared_ptr<material> mat_;  // Material de la esfera
  };

}  // namespace render

#endif
