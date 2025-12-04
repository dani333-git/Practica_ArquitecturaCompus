/**
 * Genera una imagen PPM renderizando una escena 3D
 *
 * Variables de entorno para configuración de paralelización:
 *   TBB_NUM_THREADS   - Número máximo de hilos (0 = automático)
 *   TBB_PARTITIONER   - Estrategia: "auto", "simple", "static" (default: auto)
 *   TBB_GRAIN_SIZE    - Tamaño de grano (default: 1)
 */

// Bibliotecas estándar de C++
#include <atomic>    // Para contadores atómicos (generadores thread-local)
#include <cmath>     // Para funciones matemáticas (pow)
#include <cstdlib>   // Para getenv()
#include <fstream>   // Para manejo de archivos (escritura del PPM)
#include <iostream>  // Para entrada/salida estándar (mensajes en consola)
#include <optional>  // Para std::optional
#include <random>    // Para muestreo aleatorio (antialiasing)
#include <span>      // Para std::span (evitar aritmética de punteros al manejar argv)
#include <string>    // Para std::string
#include <vector>    // Para almacenar el buffer de píxeles

// Bibliotecas de TBB para paralelización
#include <tbb/blocked_range2d.h>             // Para rangos 2D en parallel_for
#include <tbb/enumerable_thread_specific.h>  // Para almacenamiento local al hilo
#include <tbb/global_control.h>              // Para controlar el número de hilos
#include <tbb/parallel_for.h>                // Para iteraciones paralelas
#include <tbb/partitioner.h>                 // Para estrategias de partición
#include <tbb/task_arena.h>                  // Para consultar el nivel de concurrencia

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

namespace {

  /**
   * @brief Lee una variable de entorno como entero, con valor por defecto
   */
  int get_env_int(char const * name, int default_value) {
    char const * value = std::getenv(name);
    if (value == nullptr) {
      return default_value;
    }
    try {
      return std::stoi(value);
    } catch (...) {
      return default_value;
    }
  }

  /**
   * @brief Lee una variable de entorno como string, con valor por defecto
   */
  std::string get_env_string(char const * name, std::string const & default_value) {
    char const * value = std::getenv(name);
    if (value == nullptr) {
      return default_value;
    }
    return std::string(value);
  }

  /**
   * @brief Genera un número aleatorio thread-safe usando generadores locales al hilo con TBB
   *
   * Esta función implementa el patrón de generación de números aleatorios para
   * programación paralela usando tbb::enumerable_thread_specific
   *
   * Cada hilo obtiene su propio generador con una semilla única generada a partir
   * de un contador atómico global (inicializado en el main).
   *
   * @param thread_rngs  Objeto TBB con almacenamiento local al hilo para generadores
   * @param thread_dists Objeto TBB con almacenamiento local al hilo para distribuciones
   * @return double Número aleatorio en el rango [0.0, 1.0)
   */
  double random_double_tbb(
      tbb::enumerable_thread_specific<std::mt19937> & thread_rngs,
      tbb::enumerable_thread_specific<std::uniform_real_distribution<double>> & thread_dists) {
    // Accede al generador local del hilo actual
    auto & rng = thread_rngs.local();
    // Accede a la distribución local del hilo actual
    auto & dist = thread_dists.local();
    // Genera y retorna un número aleatorio
    return dist(rng);
  }

}  // namespace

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
  std::ofstream out(output_file, std::ios::out | std::ios::trunc);
  if (!out.is_open()) {
    std::cerr << "ERROR: No se pudo abrir " << output_file << " para escritura\n";
    return 1;  // Código de error
  }

  // Escribe la cabecera del formato PPM (P3 = ASCII, P6 = binario)
  out << "P3\n" << image_width << ' ' << image_height << "\n255\n";

  // CONFIGURACIÓN DE PARALELIZACIÓN

  // Semilla base para generadores aleatorios
  auto const seed_base = static_cast<std::uint64_t>(cfg.ray_rng_seed);

  // Control del número de hilos mediante variable de entorno TBB_NUM_THREADS
  // Valor 0 o no definido = automático (TBB decide)
  int const requested_threads = get_env_int("TBB_NUM_THREADS", 0);
  std::optional<tbb::global_control> thread_limiter;
  if (requested_threads > 0) {
    thread_limiter.emplace(tbb::global_control::max_allowed_parallelism, requested_threads);
  }

  // Consultar el nivel de concurrencia que usará TBB
  int const num_threads = tbb::this_task_arena::max_concurrency();
  std::cout << "Configuración de paralelización:\n";
  std::cout << "  Hilos solicitados: " << (requested_threads > 0 ? std::to_string(requested_threads) : "auto") << "\n";
  std::cout << "  Hilos TBB efectivos: " << num_threads << "\n";

  // Inicialización de generadores aleatorios locales al hilo con TBB
  // Lo que sigue implementa el patrón de generación de números aleatorios para programación
  // paralela usando tbb::enumerable_thread_specific
  tbb::enumerable_thread_specific<std::mt19937> thread_rngs{[seed_base] {
    static std::atomic<std::uint64_t> counter{0};
    auto const next_id = counter.fetch_add(1);  // Obtener un ID único por hilo
    return std::mt19937{seed_base + next_id};   // Devuelve un generador con semilla única
  }};

  // Distribución uniforme [0.0, 1.0) para muestreo
  tbb::enumerable_thread_specific<std::uniform_real_distribution<double>> thread_dists{
    [] { return std::uniform_real_distribution<double>(0.0, 1.0); }};

  // Convertir colores de fondo de std::array a render::vector
  vector light_color{cfg.background_light_color[0], cfg.background_light_color[1],
                     cfg.background_light_color[2]};
  vector dark_color{cfg.background_dark_color[0], cfg.background_dark_color[1],
                    cfg.background_dark_color[2]};

  // BUFFER PARA ALMACENAMIENTO PARALELO

  // Buffer para almacenar colores calculados en paralelo
  // Se escribe en paralelo y luego se vuelca al archivo secuencialmente
  std::vector<render::vector> pixel_buffer(static_cast<size_t>(image_width) *
                                           static_cast<size_t>(image_height));

  // RENDERIZADO PARALELO CON TBB

  // Tamaño de grano (grain size) - configurable mediante variable de entorno TBB_GRAIN_SIZE
  // Valores más grandes = menos subdivisiones, menos overhead
  // Valores más pequeños = más subdivisiones, mejor balance de carga
  int const grain_size = get_env_int("TBB_GRAIN_SIZE", 1);
  auto const grain_size_rows = static_cast<size_t>(grain_size);  // Mismo tamaño para filas y columnas
  auto const grain_size_cols = static_cast<size_t>(grain_size);

  // Estrategia de partición - configurable mediante variable de entorno TBB_PARTITIONER
  // Opciones: "auto" (default), "simple", "static"
  std::string const partitioner_type = get_env_string("TBB_PARTITIONER", "auto");

  std::cout << "  Particionador: " << partitioner_type << "\n";
  std::cout << "  Tamaño de grano: " << grain_size << "\n\n";

  // Rango 2D: filas [0, image_height), columnas [0, image_width)
  // Aqui lo que hacemos es definir el rango 2D para que TBB pueda dividir el trabajo entre hilos
  tbb::blocked_range2d<int> range(0, image_height, grain_size_rows, 0, image_width,
                                  grain_size_cols);

  // Lambda que contiene el trabajo de renderizado por subrango
  auto render_work = [&](tbb::blocked_range2d<int> const & r) {
    // Cada hilo procesa un subrango de píxeles
    for (int j = r.rows().begin(); j < r.rows().end(); ++j) {
      for (int i = r.cols().begin(); i < r.cols().end(); ++i) {
        // Muestreo por píxel (antialiasing): promediamos N muestras
        // Antialiasing mediante jittering: se añade un desplazamiento aleatorio
        render::vector pixel_color{0.0, 0.0, 0.0};

        for (int s = 0; s < cfg.samples_per_pixel; ++s) {
          // Genera números aleatorios usando generadores locales al hilo
          double const su = (i + random_double_tbb(thread_rngs, thread_dists)) /
                            static_cast<double>(image_width);
          double const sv = (j + random_double_tbb(thread_rngs, thread_dists)) /
                            static_cast<double>(image_height);

          rayo ray = cam.get_ray(su, sv);

          // Calcula color recursivamente
          pixel_color =
              pixel_color + ray_color(ray, world, cfg.max_depth, light_color, dark_color);
        }

        // Escala por número de muestras y aplica corrección gamma
        double const scale = 1.0 / static_cast<double>(cfg.samples_per_pixel);
        double const rcol  = std::pow(pixel_color.get_x() * scale, 1.0 / cfg.gamma);
        double const gcol  = std::pow(pixel_color.get_y() * scale, 1.0 / cfg.gamma);
        double const bcol  = std::pow(pixel_color.get_z() * scale, 1.0 / cfg.gamma);

        render::vector color{rcol, gcol, bcol};

        // Calcula índice en el buffer (fila j invertida para formato PPM)
        auto const buffer_row = static_cast<size_t>(image_height - 1 - j);
        auto const buffer_idx =
            buffer_row * static_cast<size_t>(image_width) + static_cast<size_t>(i);
        pixel_buffer[buffer_idx] = color;
      }
    }
  };

  // Ejecuta el bucle paralelo con el particionador seleccionado
  if (partitioner_type == "simple") {
    tbb::parallel_for(range, render_work, tbb::simple_partitioner{});
  } else if (partitioner_type == "static") {
    tbb::parallel_for(range, render_work, tbb::static_partitioner{});
  } else {
    // "auto" es el valor por defecto
    tbb::parallel_for(range, render_work, tbb::auto_partitioner{});
  }

  // ESCRITURA SECUENCIAL AL ARCHIVO

  // Escribe todos los píxeles al archivo PPM en orden
  for (auto const & color : pixel_buffer) {
    write_color(out, color);
  }

  // Cierra el archivo de salida
  out.close();

  // Mensaje de confirmación en consola
  std::cout << "✓ Render completado: " << output_file << " generado (" << image_width << "x"
            << image_height << " píxeles)\n";

  return 0;  // Código de éxito
}
