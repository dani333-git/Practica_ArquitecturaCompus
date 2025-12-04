// Implementación robusta y mínima del cargador de configuración.
// Lee pares clave: valor, ignora líneas inválidas y devuelve valores por defecto si el fichero no existe.

#include "config.hpp"
#include <fstream>
#include <iostream>
#include <sstream>
#include <string>

namespace {

  // Recorta espacios en los extremos
  inline std::string trim(std::string const & s) {
    char const * ws  = " \t\r\n";
    // Encuentra el primer carácter no blanco
    auto const start = s.find_first_not_of(ws);
    // Si toda la cadena es blanca, devuelve cadena vacía
    if (start == std::string::npos) {
      return std::string{};
    }
    // Encuentra el último carácter no blanco
    auto const end = s.find_last_not_of(ws);
    // Devuelve la subcadena recortada
    return s.substr(start, end - start + 1);
  }

  // función: detecta y reporta datos extra
  inline void check_extra_data(std::istringstream & iss, std::string const & key) {
    std::string extra;
    // Si hay más datos en la línea después de leer el valor esperado
    if (iss >> extra) {
      // Lee el resto de la línea para mostrar todo el contenido extra
      std::string rest;
      // Ignora el primer espacio en blanco
      std::getline(iss, rest);
      // Si hay más datos, los añadimos
      if (!rest.empty()) {
        extra += rest;
      }
      // Reporta error y termina
      std::cerr << "Error: Extra data after configuration value for key: [" << key << ":]\n"
                << "Extra: \"" << extra << "\"\n";
      exit(1);
    }
  }

}  // namespace

// Lee el fichero 'filename' y rellena un objeto Config con los valores encontrados
// Si el fichero no existe, devuelve un Config con valores por defecto
Config load_config(std::string const & filename) {
  Config cfg;  // valores por defecto definidos en la cabecera

  std::ifstream file(filename);
  if (!file.is_open()) {
    std::cerr << "Error: could not open configuration file: " << filename << '\n';
    exit(1);  // debe terminar si no se puede abrir
  }

  // Lee el fichero línea por línea
  std::string line;
  while (std::getline(file, line)) {
    // Ignorar líneas vacías o de comentario (# ...)
    if (line.find_first_not_of(" \t\r\n") == std::string::npos) {
      continue;
    }
    // Ignorar líneas de comentario
    if (!line.empty() and line[0] == '#') {
      continue;
    }

    // Buscar separador clave:valor
    auto const pos = line.find(':');
    // Si no se encuentra ':', línea inválida
    if (pos == std::string::npos) {
      std::cerr << "Error: Unknown configuration key: [" << line << ":]" << "\n";
      exit(1);
    }

    // Extraer clave y valor, recortando espacios
    std::string key = trim(line.substr(0, pos));
    std::string val = trim(line.substr(pos + 1));

    // Procesar cada clave conocida
    std::istringstream iss(val);
    if (key == "aspect_ratio") {
      int x{}, y{};
      // Esperamos dos enteros positivos x e y
      if (!(iss >> x >> y) or x <= 0 or y <= 0) {
        std::cerr << "Error: Invalid value for key [aspect_ratio:]\n"
                  << "Line: \"" << line << "\"\n";
        exit(1);
      }
      // Asignar la relación de aspecto
      cfg.aspect_ratio = {x, y};
      // Verificar que no haya datos extra
      check_extra_data(iss, key);

    } else if (key == "image_width") {
      int v{};
      // Esperamos un entero positivo para el ancho de imagen
      if (!(iss >> v) or v <= 0) {
        std::cerr << "Error: Invalid value for key [image_width:]\n"
                  << "Line: \"" << line << "\"\n";
        exit(1);
      }
      cfg.image_width = v;
      check_extra_data(iss, key);
      // image_height se calcula en el main no se lee aquí

    } else if (key == "gamma") {
      double v{};
      // Esperamos un valor positivo para gamma
      if (!(iss >> v) or v <= 0) {
        std::cerr << "Error: Invalid value for key [gamma:]\n"
                  << "Line: \"" << line << "\"\n";
        exit(1);
      }
      cfg.gamma = v;
      check_extra_data(iss, key);

    } else if (key == "camera_position") {
      double x{}, y{}, z{};
      // Esperamos tres valores dobles para la posición de la cámara
      if (!(iss >> x >> y >> z)) {
        std::cerr << "Error: Invalid value for key [camera_position:]\n"
                  << "Line: \"" << line << "\"\n";
        exit(1);
      }
      cfg.camera_position = {x, y, z};
      check_extra_data(iss, key);

    } else if (key == "camera_target") {
      double x{}, y{}, z{};
      // Esperamos tres valores dobles para el objetivo de la cámara
      if (!(iss >> x >> y >> z)) {
        std::cerr << "Error: Invalid value for key [camera_target:]\n"
                  << "Line: \"" << line << "\"\n";
        exit(1);
      }
      cfg.camera_target = {x, y, z};
      check_extra_data(iss, key);

    } else if (key == "camera_north") {
      double x{}, y{}, z{};
      // Esperamos tres valores dobles para el vector norte de la cámara
      if (!(iss >> x >> y >> z)) {
        std::cerr << "Error: Invalid value for key [camera_north:]\n"
                  << "Line: \"" << line << "\"\n";
        exit(1);
      }
      cfg.camera_north = {x, y, z};
      check_extra_data(iss, key);

    } else if (key == "field_of_view") {
      double v{};
      // Esperamos un valor entre 0 y 180 grados para el campo de visión
      if (!(iss >> v) or v <= 0 or v >= 180) {
        std::cerr << "Error: Invalid value for key [field_of_view:]\n"
                  << "Line: \"" << line << "\"\n";
        exit(1);
      }
      cfg.field_of_view = v;
      check_extra_data(iss, key);

    } else if (key == "samples_per_pixel") {
      int v{};
      // Esperamos un entero positivo para muestras por píxel
      if (!(iss >> v) or v <= 0) {
        std::cerr << "Error: Invalid value for key [samples_per_pixel:]\n"
                  << "Line: \"" << line << "\"\n";
        exit(1);
      }
      cfg.samples_per_pixel = v;
      check_extra_data(iss, key);

    } else if (key == "max_depth") {
      int v{};
      // Esperamos un entero positivo para la profundidad máxima
      if (!(iss >> v) or v <= 0) {
        std::cerr << "Error: Invalid value for key [max_depth:]\n"
                  << "Line: \"" << line << "\"\n";
        exit(1);
      }
      cfg.max_depth = v;
      check_extra_data(iss, key);

    } else if (key == "material_rng_seed") {
      int v{};
      // Esperamos un entero positivo para la semilla del RNG de materiales
      if (!(iss >> v) or v <= 0) {
        std::cerr << "Error: Invalid value for key [material_rng_seed:]\n"
                  << "Line: \"" << line << "\"\n";
        exit(1);
      }
      cfg.material_rng_seed = v;
      check_extra_data(iss, key);

    } else if (key == "ray_rng_seed") {
      int v{};
      // Esperamos un entero positivo para la semilla del RNG de rayos
      if (!(iss >> v) or v <= 0) {
        std::cerr << "Error: Invalid value for key [ray_rng_seed:]\n"
                  << "Line: \"" << line << "\"\n";
        exit(1);
      }
      cfg.ray_rng_seed = v;
      check_extra_data(iss, key);

    } else if (key == "background_dark_color") {
      double r{}, g{}, b{};
      // Esperamos tres valores entre 0 y 1 para el color oscuro de fondo
      if (!(iss >> r >> g >> b)) {
        std::cerr << "Error: Invalid value for key [background_dark_color:]\n"
                  << "Line: \"" << line << "\"\n";
        exit(1);
      }
      // Verificamos que los valores estén en el rango [0, 1]
      if (r < 0 or r > 1 or g < 0 or g > 1 or b < 0 or b > 1) {
        std::cerr << "Error: Invalid range for key [background_dark_color:] \n"
                  << "Line: \"" << line << "\"\n";
        exit(1);
      }
      cfg.background_dark_color = {r, g, b};
      check_extra_data(iss, key);

    } else if (key == "background_light_color") {
      double r{}, g{}, b{};
      // Esperamos tres valores entre 0 y 1 para el color claro de fondo
      if (!(iss >> r >> g >> b)) {
        std::cerr << "Error: Invalid value for key [background_light_color:]\n"
                  << "Line: \"" << line << "\"\n";
        exit(1);
      }
      // Verificamos que los valores estén en el rango [0, 1]
      if (r < 0 or r > 1 or g < 0 or g > 1 or b < 0 or b > 1) {
        std::cerr << "Error: Invalid range for key [background_light_color:] \n"
                  << "Line: \"" << line << "\"\n";
        exit(1);
      }
      cfg.background_light_color = {r, g, b};
      check_extra_data(iss, key);

    } else {
      // Clave desconocida
      std::cerr << "Error: Unknown configuration key: [" << key << "]\nLine: " << line << '\n';
      exit(1);
    }
  }

  return cfg;
}
