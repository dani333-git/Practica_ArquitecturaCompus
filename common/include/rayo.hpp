/*
 *   Definición de la clase rayo que representa un rayo en el espacio tridimensional.
 **/

#ifndef RENDER_RAYO_HPP  // Guardas de inclusion que evitan que el archivo se incluya mas de una vez
#define RENDER_RAYO_HPP

#include "vector.hpp"  // Incluimos el archivo de cabecera vector.hpp

namespace render {  // Creamos un espacio de nombres llamado render

  class rayo {  // Definimos la clase rayo
  public:
    // Constructor
    // Se toma un punto de origen y una direccion para el rayo
    rayo(vector const & origen, vector const & direccion)
        // orig{origen} inicializa el punto de origen
        // dir{direccion.normalized()} inicializa la direccion del rayo y lo convierte a un vector
        // unitario
        : orig{origen}, dir{direccion.normalized()} { }

    // nodiscard avisa si no usas el valor retornado
    [[nodiscard]] vector const & origen() const {
      return orig;
    }  // metodo que retorna el punto de origen

    [[nodiscard]] vector const & direccion() const {
      return dir;
    }  // metodo que retorna la direccion del rayo

    // Ecuacion del rayo = origen + direccion * t       P(λ) = Or + drλ
    // Se toma un valor escalar t y se calcula el punto en el espacio tridimensional que está a esa
    // distancia t desde el origen del rayo Ej: Si el origen es (1, 2, 3) y la direccion es (0, 1,
    // 0), entonces at(2) sera (1, 4, 3)
    [[nodiscard]] vector at(double t) const {
      return orig + dir * t;
    }  // metodo que retorna un punto en el rayo

  private:
    vector orig;  // Guarda el punto de origen del rayo
    vector dir;   // Guarda la direccion del rayo
  };

}  // namespace render
#endif

// Este metodo es clave para calcular intersecciones con esferas y cilindros 3D
// Determinar la posicion de un punto de impacto del rayo sobre una escena
// Generar rayos primarios desde la cámara hacia la escena
