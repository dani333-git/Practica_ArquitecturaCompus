/*
*  Proporciona funciones para el trazado de rayos en una escena 3D.
*/
#ifndef AOS_RAYTRACER_HPP
#define AOS_RAYTRACER_HPP

#include "rayo.hpp"
#include "scene.hpp"
#include "vector.hpp"
#include <ostream>

namespace aos::raytracer {

  // Escribe un color RGB (render::vector) en un stream de salida en formato PPM
  void write_color(std::ostream & out, render::vector const & c);

  // Calcula el color para un rayo trazándolo en la escena dada
  render::vector ray_color(render::rayo const & r, render::scene const & world, int depth,
                           render::vector const & light_color, render::vector const & dark_color);

}  

#endif  // AOS_RAYTRACER_HPP

