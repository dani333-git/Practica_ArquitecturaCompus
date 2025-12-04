// Header para las funciones de ray tracing usadas por la versión SOA
#pragma once

#include "../../common/include/colision_info.hpp"
#include "../../common/include/rayo.hpp"
#include "../../common/include/vector.hpp"
#include "../include/soa_scene.hpp"

namespace render {

  // Fondo gradiente
  render::vector background(render::rayo const & r, render::vector const & light_color,
                            render::vector const & dark_color);

  // Aplicar atenuación (producto componente a componente)
  render::vector apply_attenuation(render::vector const & attenuation,
                                   render::vector const & incoming);

  // Color recursivo del rayo (versión específica para SoaScene)
  render::vector ray_color(render::rayo const & r, soa::SoaScene const & world, int depth,
                           render::vector const & light_color, render::vector const & dark_color);

  // Procesa la interacción superficie-material
  render::vector process_surface_interaction(render::rayo const & r,
                                             render::colision_info const & hit,
                                             soa::SoaScene const & world, int depth,
                                             render::vector const & light_color,
                                             render::vector const & dark_color);

}  // namespace render
