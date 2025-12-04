/*
 * Define la clase Scene que contiene todos los objetos de la escena.
 * Implementa el método hit que encuentra la colisión más cercana de un rayo
 * con cualquier objeto de la escena.
 **/

#ifndef RENDER_SCENE_HPP
#define RENDER_SCENE_HPP

#include "colision_info.hpp"
#include "objeto.hpp"
#include "rayo.hpp"
#include <memory>
#include <optional>
#include <string>
#include <vector>

namespace render {

  // Clase que representa la escena completa con todos los objetos
  class scene {
  public:
    // Constructor por defecto
    scene() = default;

    // Añade un objeto a la escena
    // @param obj: puntero compartido al objeto a añadir
    // void add lo que hace es agregar el objeto a la lista de objetos de la escena
    // objetos_.push_back(obj) añade el objeto al final del vector objetos_
    void add(std::shared_ptr<objeto> const & obj) { objetos_.push_back(obj); }

    // Limpia todos los objetos de la escena
    void clear() { objetos_.clear(); }

    // Encuentra la colisión más cercana de un rayo con cualquier objeto de la escena
    // @param ray: el rayo a testear
    // @param t_min: distancia mínima válida (evita auto-intersecciones, típicamente 1e-3)
    // @param t_max: distancia máxima válida (típicamente infinito)
    // @return información de la colisión más cercana, o nullopt si no hay colisión
    [[nodiscard]] std::optional<colision_info> hit(rayo const & ray, double t_min,
                                                   double t_max) const;

    // Obtiene el número de objetos en la escena
    [[nodiscard]] size_t size() const { return objetos_.size(); }

    // Carga la escena desde un archivo de descripción
    // @param filename: ruta al archivo de escena
    // @return true si la carga fue exitosa, false si hubo error
    bool load_from_file(std::string const & filename);

  private:
    std::vector<std::shared_ptr<objeto>> objetos_;  // Lista de todos los objetos de la escena
  };

}  // namespace render

#endif
