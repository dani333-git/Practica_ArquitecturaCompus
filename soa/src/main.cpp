/*
 *   Programa principal que implementa un ray tracer básico.
 *   Genera una imagen PPM renderizando una escena 3D.
 *   Utiliza una ESTRUCTURA DE ARRAYS (SOA) para almacenar la imagen
 *   en memoria antes de guardarla.
 *
 * DIFERENCIAS vs AOS:
 *   - Se elimina write_color() (ahora está en SoaImage)
 *   - Se crea un objeto SoaImage antes del bucle de renderizado
 *   - Se llama a image.set_pixel() en lugar de write_color()
 *   - Se guarda todo al final con image.save_to_ppm()
 * -----------------------------------------------------------------------------
 */

// Bibliotecas estándar de C++
#include <algorithm>  // Para std::max
#include <cmath>      // Para funciones matemáticas (pow)
#include <fstream>    // Para manejo de archivos (escritura del PPM)
#include <iostream>   // Para entrada/salida estándar (mensajes en consola)
#include <random>     // Para muestreo aleatorio (antialiasing)
#include <string>     // Para std::string

// Cabeceras del proyecto (Common)
#include "../../common/include/camera.hpp"
#include "../../common/include/config.hpp"
#include "../../common/include/vector.hpp"

// **** CAMBIO SOA ****
// Incluimos la cabecera de nuestra nueva clase de imagen SOA
#include "../include/soa_image.hpp"
#include "../include/soa_scene.hpp"
// Funciones de ray tracing específicas de SOA (moved to soa_raytracer.hpp/.cpp)
#include "../include/soa_raytracer.hpp"

/**
 * @brief Función principal del ray tracer (versión SOA)
 */
int main(int argc, char * argv[]) {
  using namespace render;

  // Parámetros de la aplicación (idéntico a AOS)

  if (argc != 4) {
    std::cerr << "Error: Se requieren exactamente 3 argumentos\n\n";
    std::cerr << "Uso: <programa> <config_file> <scene_file> <output_file>\n\n";
    std::cerr << "Parámetros:\n";
    std::cerr << "  config_file:  Ruta al archivo de configuración\n";
    std::cerr << "  scene_file:   Ruta al archivo de escena\n";
    std::cerr << "  output_file:  Ruta al archivo de salida PPM\n\n";
    std::cerr << "Ejemplo:\n";
    std::cerr << "  render-soa config.txt scene.txt image.ppm\n";
    return 1;
  }

  // Obtener los argumentos de forma segura (evita aritmética de punteros usando std::span)
  std::span<char *> args(argv, static_cast<size_t>(argc));
  std::string const config_file = args[1];
  std::string const scene_file  = args[2];
  std::string const output_file = args[3];

  std::cout << "=== Ray Tracer SOA (Structure of Arrays) ===\n";
  std::cout << "Parámetros:\n";
  std::cout << "  Archivo de configuración: " << config_file << "\n";
  std::cout << "  Archivo de escena: " << scene_file << "\n";
  std::cout << "  Archivo de salida: " << output_file << "\n\n";

  // Carga de configuración (idéntico a AOS)
  
  Config cfg          = load_config(config_file);
  int image_width     = cfg.image_width;
  double aspect_ratio = static_cast<double>(cfg.aspect_ratio[0]) / cfg.aspect_ratio[1];
  int image_height    = std::max(1, static_cast<int>(image_width / aspect_ratio));

  std::cout << "Configuración cargada:\n";
  std::cout << "  Resolución: " << image_width << "x" << image_height << " píxeles\n";
  std::cout << "  Relación de aspecto: " << cfg.aspect_ratio[0] << ":" << cfg.aspect_ratio[1]
            << "\n";
  std::cout << "  Gamma: " << cfg.gamma << "\n";
  std::cout << "  Muestras por píxel: " << cfg.samples_per_pixel << "\n";
  std::cout << "  Profundidad máxima: " << cfg.max_depth << "\n";
  std::cout << "  Campo de visión: " << cfg.field_of_view << "°\n\n";

  // Configuración de la cámara virtual (idéntico a AOS)
  
  vector lookfrom{cfg.camera_position[0], cfg.camera_position[1], cfg.camera_position[2]};
  vector lookat{cfg.camera_target[0], cfg.camera_target[1], cfg.camera_target[2]};
  vector vup{cfg.camera_north[0], cfg.camera_north[1], cfg.camera_north[2]};
  double vfov = cfg.field_of_view;
  camera cam{lookfrom, lookat, vup, vfov, aspect_ratio};

  // Construcción de la escena 3D (idéntico a AOS)

  soa::SoaScene world;
  if (!world.load_from_file(scene_file)) {
    std::cerr << "ERROR: No se pudo cargar la escena desde '" << scene_file << "'\n";
    return 1;
  }

  // CAMBIO SOA 
  // CREACIÓN DEL BÚFER DE IMAGEN (SOA)
  // En lugar de abrir el archivo ahora, creamos nuestro objeto de imagen en memoria.

  std::cout << "Creando búfer de imagen (SOA) de " << image_width << "x" << image_height << "...\n";
  std::cout << "  Memoria reservada: " << (image_width * image_height * 3 / 1024.0 / 1024.0)
            << " MB\n\n";

  SoaImage image{image_width, image_height};

  // Bucle principal de renderizado

  std::cout << "Renderizando";
  std::cout.flush();

  // Inicializa generador aleatorio (idéntico a AOS)
  std::mt19937 rng(static_cast<std::mt19937::result_type>(cfg.ray_rng_seed));
  std::uniform_real_distribution<double> uni_dist(0.0, 1.0);

  // Convertir colores de fondo (idéntico a AOS)
  vector light_color{cfg.background_light_color[0], cfg.background_light_color[1],
                     cfg.background_light_color[2]};
  vector dark_color{cfg.background_dark_color[0], cfg.background_dark_color[1],
                    cfg.background_dark_color[2]};

  // Itera sobre cada píxel (idéntico a AOS)
  int progress_interval = image_height / 10;  // Para mostrar progreso
  for (int j = image_height - 1; j >= 0; --j) {
    // Mostrar progreso cada 10%
    if (progress_interval > 0 and (image_height - 1 - j) % progress_interval == 0) {
      std::cout << ".";
      std::cout.flush();
    }

    for (int i = 0; i < image_width; ++i) {
      // Muestreo por píxel (idéntico a AOS)
      render::vector pixel_color{0.0, 0.0, 0.0};
      for (int s = 0; s < cfg.samples_per_pixel; ++s) {
        double su   = (i + uni_dist(rng)) / static_cast<double>(image_width);
        double sv   = (j + uni_dist(rng)) / static_cast<double>(image_height);
        rayo r      = cam.get_ray(su, sv);
        pixel_color = pixel_color + ray_color(r, world, cfg.max_depth, light_color, dark_color);
      }

      // Escala y gamma (idéntico a AOS)
      double scale = 1.0 / static_cast<double>(cfg.samples_per_pixel);
      double rcol  = std::pow(pixel_color.get_x() * scale, 1.0 / cfg.gamma);
      double gcol  = std::pow(pixel_color.get_y() * scale, 1.0 / cfg.gamma);
      double bcol  = std::pow(pixel_color.get_z() * scale, 1.0 / cfg.gamma);

      render::vector color{rcol, gcol, bcol};

      // CAMBIO SOA 
      // En lugar de escribir al archivo (write_color),
      // guardamos el píxel en nuestro objeto de imagen SOA.
      image.set_pixel(i, j, color);
    }
  }

  std::cout << " ✓\n\n";

  // CAMBIO SOA 
  // Guardado de la imagen desde el búfer
  // Ahora que el renderizado ha terminado, volcamos el búfer al archivo.

  std::cout << "Guardando imagen en " << output_file << "...\n";

  // Abre el archivo de salida
  std::ofstream out(output_file, std::ios::out bitor std::ios::trunc);
  if (!out.is_open()) {
    std::cerr << "ERROR: No se pudo abrir " << output_file << " para escritura\n";
    return 1;
  }

  // Llama al método de guardado de la clase SoaImage
  // Esta función escribirá la cabecera PPM y luego los datos de los 3 vectores.
  image.save_to_ppm(out);

  // Cierra el archivo
  out.close();

  // Mensaje de confirmación (idéntico a AOS)
  std::cout << "✓ Render completado: " << output_file << " generado (" << image_width << "x"
            << image_height << " píxeles)\n";
  std::cout << "  Estructura: SOA (Structure of Arrays)\n";

  return 0;  // Código de éxito
}
