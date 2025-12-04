/**
* Define la estructura Config que contiene los parámetros de configuración del renderizador.
* Declaramos la función load_config que lee un archivo de configuración y devuelve un objeto Config.
*/

#ifndef CONFIG_HPP
#define CONFIG_HPP

#include <array>
#include <string>

struct Config {
  // Aspect ratio (ancho, alto)
  std::array<int, 2> aspect_ratio = {16, 9};

  // Imagewn
  int image_width = 1'920;  // ancho de imagen (por def)
  // La altura de la imagen se puede calcular dividiendo la anchura entre la relación de aspecto.”
  // asi que lo calculamos en la funcion
  int image_height = 0;    //  se calculará después
  double gamma     = 2.2;  // corrección gamma (por def)

  // Punto de vista
  std::array<double, 3> camera_position = {0.0, 0.0, -10.0};  // coord del punto de vista (por def)
  std::array<double, 3> camera_target   = {0.0, 0.0, 0.0};    // destino de la vision (por def)
  std::array<double, 3> camera_north    = {0.0, 1.0, 0.0};    // dirección norte (por def)
  double field_of_view                  = 90.0;               // angulo de campo de vision

  // Ray tracing
  int samples_per_pixel = 20;  // muestras por pixel
  int max_depth         = 5;

  //
  int material_rng_seed = 13;
  int ray_rng_seed      = 19;

  // Colores de fondo
  std::array<double, 3> background_dark_color  = {0.25, 0.5, 1};
  std::array<double, 3> background_light_color = {1.0, 1.0, 1.0};
};

// Declaramos la función que leerá el archivo de configuración
Config load_config(std::string const & filename);

#endif
