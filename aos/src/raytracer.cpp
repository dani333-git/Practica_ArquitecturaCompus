// Implementacion del raytracer

#include "../include/raytracer.hpp"
#include "material.hpp"
#include <cmath>
#include <iostream>
// Incluimos <limits> para poder usar std::numeric_limits<double>::infinity que representa el infinito
#include <limits>

namespace aos::raytracer {

  /**
   * @brief Escribe un color RGB (render::vector) en un stream de salida en formato PPM
   * @param out El flujo de salida por ejemplo un archivo de imagen o una consola
   * @param c El color a escribir, donde cada componente (x, y, z) está en el rango [0,1]
   */

  void write_color(std::ostream & out, render::vector const & c) {
    // Definimos una función lambda llamada clamp01 para limitar los valores al rango [0,1]
    // Su trabajo es asegurar que los valores de color no salgan del rango válido
    auto clamp01 = [](double x) {
      if (x < 0.0) {
        return 0.0;
      }
      if (x > 1.0) {
        return 1.0;
      }
      return x;
    };

    // Aplicamos clamp01 a cada componente del color (R, G, B)
    // Luego escalamos al rango [0,255] y convertimos a entero
    int const ir = static_cast<int>(255.999 * clamp01(c.get_x()));  // Componente roja
    int const ig = static_cast<int>(255.999 * clamp01(c.get_y()));  // Componente verde
    int const ib = static_cast<int>(255.999 * clamp01(c.get_z()));  // Componente azul

    // Escribimos los valores de salida separados por espacios
    out << ir << ' ' << ig << ' ' << ib << '\n';
  }

  // Todo lo que definimos aqui dentro solo será visible dentro de este archivo
  namespace {

    /** 
    * @brief Calcula el color de fondo para un rayo dado 
    * Crea un degradado entre light_color y dark_color basado en la dirección del rayo
    */

    render::vector background(render::rayo const & r, render::vector const & light_color,
                              render::vector const & dark_color) {
      // Obtenemos la direccion del rayo y la normalizamos
      render::vector unit_dir = r.direccion().normalized();
      // Usar la componente Y para interpolar entre los dos colores
      // La convertimos a un valor 't' que va de 0.0 a 1.0
      double t                = 0.5 * (unit_dir.get_y() + 1.0);
      // Interpolamos linealmente entre light_color y dark_color usando 't'
      // Cuando t=0.0 devuelve light_color, cuando t=1.0 devuelve dark_color
      // Cuando t está entre 0 y 1, mezcla ambos colores proporcionalmente
      return (1.0 - t) * light_color + t * dark_color;
    }

    /** 
    * @brief Comprueba si un rayo intersecta con algún objeto en la escena
    */
    std::optional<render::colision_info> check_intersection(render::rayo const & r,
                                                            render::scene const & world) {
      
      double const t_min = 0.001;  // No queremos intersecciones muy cercanas (auto-intersección)
      double const t_max = std::numeric_limits<double>::infinity();  // El rayo puede ir hasta el infinito

      // Le pedimos a la escena que verifique si alguno de sus objetos es intersectado por el rayo 'r' dentro del rango [t_min, t_max]
      return world.hit(r, t_min, t_max);
    }

    /** 
    * @brief Aplica la atenuacion (el color de un material) al color que viene rebotado
    * Esto es una multiplicación componente a componente 
    */
    render::vector apply_attenuation(render::vector const & attenuation,
                                     render::vector const & incoming) {
      return render::vector{attenuation.get_x() * incoming.get_x(),   
                            attenuation.get_y() * incoming.get_y(),
                            attenuation.get_z() * incoming.get_z()};
    }
    /** 
    * @brief Funcion recursiva para calcular el color entrante de un rayo dispersado
    * Llama a ray_color con el nuevo rayo rebotado y un nivel de profundidad menor
    */
    render::vector compute_incoming_color(render::rayo const & scattered_ray,
                                          render::scene const & world, int depth,
                                          render::vector const & light_color,
                                          render::vector const & dark_color) {
      // Llamamos recursivamente a ray_color para obtener el color del rayo dispersado
      return ray_color(scattered_ray, world, depth - 1, light_color, dark_color);
    }

    /** 
    * @brief Procesa lo que ocurre cuando un rayo intersecta con una superficie
    * Calcula el rebote, atenuacion y el color resultante
    */
    render::vector process_surface_interaction(render::rayo const & r,
                                               render::colision_info const & hit,
                                               render::scene const & world, int depth,
                                               render::vector const & light_color,
                                               render::vector const & dark_color) {
      // Le preguntamos al *material* del objeto golpeado (hit.mat) qué debe hacer el rayo
      // El material decide si el rayo se absorbe, se refleja (espejo), se refracta (cristal), o se dispersa (mate)
      auto scatter_opt = hit.mat->scatter(r, hit);

      // Si el material absorbio el rayo (superficie negra perfecta)
      if (!scatter_opt.has_value()) {
        return render::vector{0.0, 0.0, 0.0};  // Devolvemos negro
      }
      // Si el material disperso el rayo, obtenemos los datos del rebote
      auto const & scatter_result = scatter_opt.value();
      // Calculamos el color entrante del rayo dispersado recursivamente
      render::vector incoming = compute_incoming_color(scatter_result.rayo_dispersado, world, depth,
                                                       light_color, dark_color);

      // Combinamos el color de la superficie (atenuacion) con el color que trae el rayo rebotado (incoming).
      return apply_attenuation(scatter_result.atenuacion, incoming);
    }

  }  /** 
   * @brief Calcula el color para un rayo trazándolo en la escena dada
   * Esta funcion es recursiva y sigue el camino del rayo mientras rebota en los objetos hasta que se pierde en el fondo o alcanza la profundidad máxima
   * @param r El rayo a trazar
   * @param world La escena 3D que contiene los objetos
   * @param depth La profundidad máxima de recursión para rebotes
   * @param light_color Color de fondo claro
   * @param dark_color Color de fondo oscuro
   */
  render::vector ray_color(render::rayo const & r, render::scene const & world, int depth,
                           render::vector const & light_color, render::vector const & dark_color) {
    // Si hemos alcanzado la profundidad máxima de recursión, devolvemos negro
    // Crucial para evitar bucles infinitos (ej: dos superficies reflectantes enfrentadas)
    if (depth <= 0) {
      return render::vector{0.0, 0.0, 0.0};
    }

    // Comprobamos si el rayo intersecta con algún objeto en la escena
    auto hit = check_intersection(r, world);
    // Decidir el color basado en si hubo intersección o no
    if (!hit.has_value()) {
      // Si no hubo intersección, devolvemos el color de fondo
      return background(r, light_color, dark_color);
    }
    // Si hubo intersección, el hit contiene los detalles de la colision 
    // Llamamos a process_surface_interaction para manejar el rebote y calcular el color resultante
    return process_surface_interaction(r, *hit, world, depth, light_color, dark_color);
  }

} 
