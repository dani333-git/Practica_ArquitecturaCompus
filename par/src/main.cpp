/**
 * Genera una imagen PPM renderizando una escena 3D
 */

// Bibliotecas estándar de C++
#include <atomic>    // Para contadores atómicos (generadores thread-local)
#include <cmath>     // Para funciones matemáticas (pow)
#include <fstream>   // Para manejo de archivos (escritura del PPM)
#include <iostream>  // Para entrada/salida estándar (mensajes en consola)
#include <random>    // Para muestreo aleatorio (antialiasing)
#include <span>      // Para std::span (evitar aritmética de punteros al manejar argv)
#include <string>    // Para std::string

// Cabeceras del proyecto
#include "../../common/include/camera.hpp"
#include "../../common/include/config.hpp"
#include "../../common/include/scene.hpp"
#include "../../common/include/vector.hpp"

// Raytracer (write_color, ray_color) importados desde aos/src/raytracer.cpp
#include "../include/raytracer.hpp"

// Transfiere las funciones al ámbito del archivo para mantener las llamadas sin cambios
using aos::raytracer::ray_color;    // Función principal de trazado de rayos
using aos::raytracer::write_color;  // Función para escribir colores en formato PPM

/**
 * @brief Genera un número aleatorio thread-safe usando generadores locales al hilo
 *
 * Esta función implementa el patrón de generación de números aleatorios para
 * programación paralela usando thread_local. Cada hilo obtiene su propio generador
 * con una semilla única generada a partir de un contador atómico global.
 *
 * Siguiendo el patrón del enunciado (Listado 4):
 * - counter: Variable atómica estática compartida por todos los hilos
 * - thread_rng: Generador local al hilo, cada hilo tiene su propia copia
 * - thread_dist: Distribución local al hilo
 *
 * @param seed_base Semilla base para inicializar los generadores
 * @return double Número aleatorio en el rango [0.0, 1.0)
 */
double random_double_thread_safe(std::uint64_t seed_base) {
  // Contador atómico estático: se incrementa cada vez que un nuevo hilo
  // necesita inicializar su generador. Compartido por todos los hilos.
  static std::atomic<std::uint64_t> counter{0};

  // Generador local al hilo: cada hilo tiene su propia copia.
  // Se inicializa la primera vez que el hilo entra en esta función.
  thread_local std::mt19937 thread_rng{[seed_base]() {
    std::uint64_t const thread_seed = seed_base + counter.fetch_add(1);
    return thread_seed;
  }()};

  // Distribución uniforme local al hilo
  thread_local std::uniform_real_distribution<double> thread_dist(0.0, 1.0);

  return thread_dist(thread_rng);
}

/**
 * @brief Función principal del programa de renderizado
 *
 * Flujo de ejecución:
 * 1. Carga la configuración de la imagen (ancho, alto)
 * 2. Configura la cámara virtual (posición, orientación, FOV)
 * 3. Crea la escena 3D con objetos y materiales
 * 4. Por cada píxel de la imagen:
 *    - Genera un rayo desde la cámara hacia ese píxel
 *    - Comprueba si el rayo intersecta con algún objeto
 *    - Calcula el color correspondiente
 * 5. Guarda la imagen en formato PPM
 */
int main(int argc, char * argv[]) {
  using namespace render;

  // Verificar que se pasen exactamente 3 argumentos (más el nombre del programa)
  if (argc != 4) {
    std::cerr << "Error: Se requieren exactamente 3 argumentos\n\n";
    std::cerr << "Uso: <programa> <config_file> <scene_file> <output_file>\n\n";
    std::cerr << "Parámetros:\n";
    std::cerr << "  config_file:  Ruta al archivo de configuración\n";
    std::cerr << "  scene_file:   Ruta al archivo de escena\n";
    std::cerr << "  output_file:  Ruta al archivo de salida PPM\n\n";
    std::cerr << "Ejemplo:\n";
    std::cerr << "  render-par config.txt scene.txt image.ppm\n";
    return 1;
  }
  // Obtener los argumentos de forma segura (evita aritmética de punteros usando std::span)
  std::span<char *> args(argv, static_cast<size_t>(argc));
  std::string const config_file = args[1];
  std::string const scene_file  = args[2];
  std::string const output_file = args[3];

  std::cout << "Parámetros:\n";
  std::cout << "  Archivo de configuración: " << config_file << "\n";
  std::cout << "  Archivo de escena: " << scene_file << "\n";
  std::cout << "  Archivo de salida: " << output_file << "\n\n";

  // Carga la configuración desde el archivo especificado
  Config cfg = load_config(config_file);

  // Usa los valores de configuración
  int image_width     = cfg.image_width;
  double aspect_ratio = static_cast<double>(cfg.aspect_ratio[0]) / cfg.aspect_ratio[1];

  // Calcula image_height a partir del aspect_ratio
  int image_height = std::max(1, static_cast<int>(image_width / aspect_ratio));

  std::cout << "Configuración cargada:\n";
  std::cout << "  Resolución: " << image_width << "x" << image_height << " píxeles\n";
  std::cout << "  Relación de aspecto: " << cfg.aspect_ratio[0] << ":" << cfg.aspect_ratio[1]
            << "\n";
  std::cout << "  Gamma: " << cfg.gamma << "\n";
  std::cout << "  Muestras por píxel: " << cfg.samples_per_pixel << "\n";
  std::cout << "  Profundidad máxima: " << cfg.max_depth << "\n";
  std::cout << "  Campo de visión: " << cfg.field_of_view << "°\n";

  // Configuración de la cámara virtual

  // Usa los parámetros de la cámara desde la configuración
  // Convertir de std::array a render::vector
  vector lookfrom{cfg.camera_position[0], cfg.camera_position[1], cfg.camera_position[2]};
  vector lookat{cfg.camera_target[0], cfg.camera_target[1], cfg.camera_target[2]};
  vector vup{cfg.camera_north[0], cfg.camera_north[1], cfg.camera_north[2]};
  double vfov = cfg.field_of_view;

  // Crea la cámara con todos los parámetros
  camera cam{lookfrom, lookat, vup, vfov, aspect_ratio};

  // Carga la escena desde el archivo especificado como parámetro
  scene world;

  if (!world.load_from_file(scene_file)) {
    std::cerr << "ERROR: No se pudo cargar la escena desde '" << scene_file << "'\n";
    return 1;
  }

  // Abre el archivo de salida en modo texto, sobrescribiendo si existe
  std::ofstream out(output_file, std::ios::out bitor std::ios::trunc);
  if (!out.is_open()) {
    std::cerr << "ERROR: No se pudo abrir " << output_file << " para escritura\n";
    return 1;  // Código de error
  }

  // Escribe la cabecera del formato PPM (P3 = ASCII, P6 = binario)
  // Formato: "P3\n<ancho> <alto>\n<valor_máximo>\n"
  out << "P3\n" << image_width << ' ' << image_height << "\n255\n";

  // Almacenar semilla base para generadores thread-local
  std::uint64_t const seed_base = static_cast<std::uint64_t>(cfg.ray_rng_seed);

  // Convertir colores de fondo de std::array a render::vector
  vector light_color{cfg.background_light_color[0], cfg.background_light_color[1],
                     cfg.background_light_color[2]};
  vector dark_color{cfg.background_dark_color[0], cfg.background_dark_color[1],
                    cfg.background_dark_color[2]};

  // Itera sobre cada píxel de la imagen
  // j: fila (de arriba a abajo, por eso va de height-1 a 0)
  // i: columna (de izquierda a derecha)
  for (int j = image_height - 1; j >= 0; --j) {
    for (int i = 0; i < image_width; ++i) {
      // Muestreo por píxel (antialiasing): promediamos N muestras
      // Antialiasing mediante jittering: se añade un desplazamiento aleatorio
      // Antialiasing es una técnica para reducir el aliasing (bordes dentados)
      // Jittering lo que hace es añadir un pequeño desplazamiento aleatorio a las coordenadas del
      // píxel para suavizar los bordes y reducir el efecto de aliasing.
      render::vector pixel_color{0.0, 0.0, 0.0};
      for (int s = 0; s < cfg.samples_per_pixel; ++s) {
        double su = (i + random_double_thread_safe(seed_base)) /
                    static_cast<double>(image_width);  // Muestreo aleatorio thread-safe en u
        double sv = (j + random_double_thread_safe(seed_base)) /
                    static_cast<double>(image_height);  // Muestreo aleatorio thread-safe en v
        rayo r = cam.get_ray(su, sv);

        // Calcula color recursivamente
        pixel_color = pixel_color + ray_color(r, world, cfg.max_depth, light_color, dark_color);
      }

      // Escala por número de muestras y aplica corrección gamma
      double scale = 1.0 / static_cast<double>(cfg.samples_per_pixel);
      double rcol  = std::pow(pixel_color.get_x() * scale, 1.0 / cfg.gamma);
      double gcol  = std::pow(pixel_color.get_y() * scale, 1.0 / cfg.gamma);
      double bcol  = std::pow(pixel_color.get_z() * scale, 1.0 / cfg.gamma);

      render::vector color{rcol, gcol, bcol};
      write_color(out, color);
    }
  }

  // Cierra el archivo de salida
  out.close();

  // Mensaje de confirmación en consola
  std::cout << "✓ Render completado: " << output_file << " generado (" << image_width << "x"
            << image_height << " píxeles)\n";

  return 0;  // Código de éxito
}
