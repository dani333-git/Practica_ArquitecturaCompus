/*
* Define la clase Camera que representa la cámara virtual desde la cual
* se renderiza la escena. Implementa el cálculo de rayos para cada píxel
* de la imagen según la proyección en perspectiva.
 **/

#ifndef RENDER_CAMERA_HPP
#define RENDER_CAMERA_HPP

#include "rayo.hpp"
#include "vector.hpp"
#include <cmath>

namespace render {

  // Clase que representa la cámara virtual
  class camera {
  public:
    // Constructor que define la cámara usando los parámetros estándar
    // @param lookfrom: posición de la cámara en el espacio 3D
    // @param lookat: punto hacia donde mira la cámara
    // @param vup: vector "arriba" (típicamente (0,1,0) para Y-up)
    // @param vfov: campo de visión vertical en grados
    // @param aspect_ratio: relación de aspecto (ancho/alto) de la imagen
    camera(vector const & lookfrom, vector const & lookat, vector const & vup, double vfov,
           double aspect_ratio)
        : origin_{lookfrom} {
      // Convierte el campo de visión de grados a radianes
      double theta = vfov * M_PI / 180.0;
      // Calcula la altura de la ventana de proyección
      // La mitad del ángulo determina cuánto se extiende verticalmente
      double h = std::tan(theta / 2.0);

      // Altura y ancho de la ventana de proyección (viewport)
      double viewport_height = 2.0 * h;
      double viewport_width  = aspect_ratio * viewport_height;

      // Calcula el sistema de coordenadas de la cámara (base ortonormal)
      // w: vector que apunta desde lookat hacia la cámara (eje z de la cámara)
      w_ = (lookfrom - lookat).normalized();
      // u: vector que apunta hacia la derecha (eje x de la cámara)
      u_ = vup.cross(w_).normalized();
      // v: vector que apunta hacia arriba (eje y de la cámara)
      v_ = w_.cross(u_);

      // Calcula los vectores que definen la ventana de proyección
      // horizontal: vector completo que va del borde izquierdo al derecho del viewport
      horizontal_ = viewport_width * u_;
      // vertical: vector completo que va del borde inferior al superior del viewport
      vertical_ = viewport_height * v_;

      // Calcula la esquina inferior izquierda de la ventana de proyección
      // Partimos del origen, retrocedemos una unidad en la dirección de la cámara (w_),
      // y luego nos movemos a la esquina inferior izquierda del viewport
      lower_left_corner_ = origin_ - horizontal_ / 2.0 - vertical_ / 2.0 - w_;
    }

    // Genera un rayo que pasa por las coordenadas (u, v) de la ventana de proyección
    // @param u: coordenada horizontal normalizada [0, 1] (0=izquierda, 1=derecha)
    // @param v: coordenada vertical normalizada [0, 1] (0=abajo, 1=arriba)
    // @return rayo que parte de la cámara y pasa por el punto (u,v) del viewport
    [[nodiscard]] rayo get_ray(double u, double v) const {
      // Calcula el punto exacto en la ventana de proyección
      // Empezamos en la esquina inferior izquierda y nos movemos:
      // - u * horizontal_ hacia la derecha
      // - v * vertical_ hacia arriba
      vector punto_en_viewport = lower_left_corner_ + u * horizontal_ + v * vertical_;

      // Crea el rayo desde el origen de la cámara hacia el punto del viewport
      // La dirección es (punto_en_viewport - origin_)
      return {origin_, punto_en_viewport - origin_};
    }

  private:
    vector origin_;             // Posición de la cámara
    vector lower_left_corner_;  // Esquina inferior izquierda de la ventana de proyección
    vector horizontal_;         // Vector horizontal del viewport (ancho completo)
    vector vertical_;           // Vector vertical del viewport (alto completo)
    vector u_, v_, w_;          // Base ortonormal de la cámara (sistema de coordenadas local)
  };

}  // namespace render

#endif
