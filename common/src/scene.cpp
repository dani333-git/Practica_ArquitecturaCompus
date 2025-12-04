/*
 * Implementación de la clase Scene que gestiona todos los objetos de la escena.
 **/

#include "scene.hpp"
#include "cilindro.hpp"
#include "esfera.hpp"
#include "material.hpp"
#include <fstream>
#include <iostream>
#include <map>
#include <sstream>

namespace {

  // Recorta espacios en los extremos
  inline std::string trim(std::string const & s) {
    char const * whitespace_chars = " \t\r\n";
    auto const start_pos          = s.find_first_not_of(whitespace_chars);
    if (start_pos == std::string::npos) {
      return std::string{};
    }
    auto const end_pos = s.find_last_not_of(whitespace_chars);
    return s.substr(start_pos, end_pos - start_pos + 1);
  }

  // Detecta y reporta datos extra después de parseo válido
  inline void check_extra_data(std::istringstream & iss, std::string const & entity,
                               std::string const & full_line) {
    std::string extra;
    if (iss >> extra) {
      std::string rest;
      std::getline(iss, rest);
      if (!rest.empty()) {
        extra += rest;
      }
      std::cerr << "Error: Extra data after configuration value for key: [" << entity << "]\n"
                << "Extra: \"" << extra << "\"\n"
                << "Line: \"" << full_line << "\"\n";
      exit(1);
    }
  }

}  // namespace

namespace render {

  // Encuentra la colisión más cercana de un rayo con cualquier objeto de la escena
  std::optional<colision_info> scene::hit(rayo const & ray, double t_min, double t_max) const {
    std::optional<colision_info> closest_collision = std::nullopt;
    double closest_t                               = t_max;

    // Itera sobre todos los objetos de la escena
    for (auto const & object_ptr : objetos_) {
      auto collision = object_ptr->hit(ray, t_min, closest_t);
      if (collision.has_value()) {
        closest_t         = collision->t;
        closest_collision = collision;
      }
    }
    return closest_collision;
  }

  // Carga la escena desde un archivo de descripción
  bool scene::load_from_file(std::string const & filename) {
    std::ifstream file(filename);
    if (!file.is_open()) {
      std::cerr << "Error: No se pudo abrir el archivo de escena: " << filename << "\n";
      return false;
    }

    // Diccionario de materiales: nombre -> material
    std::map<std::string, std::shared_ptr<material>> materiales;

    std::string line;

    while (std::getline(file, line)) {
      // Guardar línea original para mensajes de error
      std::string const & original_line = line;

      // Saltar líneas vacías o con solo espacios/tabs
      std::string trimmed_line = trim(line);
      if (trimmed_line.empty() or trimmed_line[0] == '#') {
        continue;
      }

      std::istringstream iss(line);
      std::string tipo;
      iss >> tipo;

      if (tipo.empty()) {
        continue;
      }

      // PARSEO DE MATERIALES
    
      if (tipo == "matte:") {
        std::string material_name;
        double red   = 0.0;
        double green = 0.0;
        double blue  = 0.0;

        // Leer parámetros: nombre y color RGB
        if (!(iss >> material_name >> red >> green >> blue)) {
          std::cerr << "Error: Invalid matte material parameters\n";
          std::cerr << "Line: \"" << original_line << "\"\n";
          exit(1);
        }

        // Validar valores en [0, 1]
        if (red < 0.0 or red > 1.0 or green < 0.0 or green > 1.0 or blue < 0.0 or blue > 1.0) {
          std::cerr << "Error: Invalid matte material parameters\n";
          std::cerr << "Line: \"" << original_line << "\"\n";
          exit(1);
        }

        // Verificar datos extra
        check_extra_data(iss, "matte:", original_line);

        // Verificar material duplicado
        if (materiales.contains(material_name)) {
          std::cerr << "Error: Material with name [" << material_name << "] already exists\n";
          std::cerr << "Line: \"" << original_line << "\"\n";
          exit(1);
        }

        // Crear y almacenar el material
        auto mat = std::make_shared<matte>(vector{red, green, blue});
        materiales[material_name] = mat;

      } else if (tipo == "metal:") {
        std::string material_name;
        double red       = 0.0;
        double green     = 0.0;
        double blue      = 0.0;
        double fuzziness = 0.0;

        // Leer parámetros: nombre, color RGB y fuzziness
        if (!(iss >> material_name >> red >> green >> blue >> fuzziness)) {
          std::cerr << "Error: Invalid metal material parameters\n";
          std::cerr << "Line: \"" << original_line << "\"\n";
          exit(1);
        }

        // Validar valores en [0, 1]
        if (red < 0.0 or red > 1.0 or green < 0.0 or green > 1.0 or blue < 0.0 or blue > 1.0) {
          std::cerr << "Error: Invalid metal material parameters\n";
          std::cerr << "Line: \"" << original_line << "\"\n";
          exit(1);
        }

        // Verificar datos extra
        check_extra_data(iss, "metal:", original_line);

        // Verificar material duplicado
        if (materiales.contains(material_name)) {
          std::cerr << "Error: Material with name [" << material_name << "] already exists\n";
          std::cerr << "Line: \"" << original_line << "\"\n";
          exit(1);
        }

        auto mat                  = std::make_shared<metal>(vector{red, green, blue}, fuzziness);
        materiales[material_name] = mat;

      } else if (tipo == "refractive:") {
        std::string material_name;
        double refractive_index = 0.0;

        // Leer parámetros: nombre y índice de refracción
        if (!(iss >> material_name >> refractive_index)) {
          std::cerr << "Error: Invalid refractive material parameters\n";
          std::cerr << "Line: \"" << original_line << "\"\n";
          exit(1);
        }

        // Verificar datos extra
        check_extra_data(iss, "refractive:", original_line);

        // Verificar material duplicado
        if (materiales.contains(material_name)) {
          std::cerr << "Error: Material with name [" << material_name << "] already exists\n";
          std::cerr << "Line: \"" << original_line << "\"\n";
          exit(1);
        }

        auto mat                  = std::make_shared<refractive>(refractive_index);
        materiales[material_name] = mat;

      }
  
      // PARSEO DE OBJETOS
  
      else if (tipo == "sphere:")
      {
        double center_x      = 0.0;
        double center_y      = 0.0;
        double center_z      = 0.0;
        double sphere_radius = 0.0;
        std::string material_name;

        // Leer parámetros: centro (x,y,z), radio y nombre del material
        if (!(iss >> center_x >> center_y >> center_z >> sphere_radius >> material_name)) {
          std::cerr << "Error: Invalid sphere parameters\n";
          std::cerr << "Line: \"" << original_line << "\"\n";
          exit(1);
        }

        // Validar radio
        if (sphere_radius <= 0.0) {
          std::cerr << "Error: Invalid sphere parameters\n";
          std::cerr << "Line: \"" << original_line << "\"\n";
          exit(1);
        }

        // Verificar datos extra
        check_extra_data(iss, "sphere:", original_line);

        // Buscar material
        auto mat_it = materiales.find(material_name);
        if (mat_it == materiales.end()) {
          std::cerr << "Error: Material not found: [" << material_name << "]\n";
          std::cerr << "Line: \"" << original_line << "\"\n";
          exit(1);
        }

        auto esf = std::make_shared<esfera>(vector{center_x, center_y, center_z}, sphere_radius,
                                            mat_it->second);
        add(esf);

      } else if (tipo == "cylinder:") {
        double center_x        = 0.0;
        double center_y        = 0.0;
        double center_z        = 0.0;
        double cylinder_radius = 0.0;
        double axis_x          = 0.0;
        double axis_y          = 0.0;
        double axis_z          = 0.0;
        std::string material_name;

        // Leer parámetros: centro (x,y,z), radio, eje (x,y,z) y nombre del material
        if (!(iss >>
              center_x >>
              center_y >>
              center_z >>
              cylinder_radius >>
              axis_x >>
              axis_y >>
              axis_z >>
              material_name))
        {
          std::cerr << "Error: Invalid cylinder parameters\n";
          std::cerr << "Line: \"" << original_line << "\"\n";
          exit(1);
        }

        // Validar radio
        if (cylinder_radius <= 0.0) {
          std::cerr << "Error: Invalid cylinder parameters\n";
          std::cerr << "Line: \"" << original_line << "\"\n";
          exit(1);
        }

        // Verificar datos extra
        check_extra_data(iss, "cylinder:", original_line);

        // Buscar material
        auto mat_it = materiales.find(material_name);
        if (mat_it == materiales.end()) {
          std::cerr << "Error: Material not found: [" << material_name << "]\n";
          std::cerr << "Line: \"" << original_line << "\"\n";
          exit(1);
        }

        // Calcular la altura como la magnitud del vector eje
        vector axis_vec{axis_x, axis_y, axis_z};
        double axis_height = axis_vec.magnitude();
        auto cil = std::make_shared<cilindro>(vector{center_x, center_y, center_z}, axis_vec,
                                              cylinder_radius, axis_height, mat_it->second);
        add(cil);

      } else {
        // Eliminar el ':' final si existe para el mensaje de error
        std::string entity_name = tipo;
        if (!entity_name.empty() and entity_name.back() == ':') {
          entity_name.pop_back();
        }
        std::cerr << "Error: Unknown scene entity: " << entity_name << "\n";
        exit(1);
      }
    }

    // Cerrar el archivo después de leer
    file.close();
    std::cout << "Escena cargada: " << materiales.size() << " materiales, " << size()
              << " objetos\n";
    return true;
  }

}  // namespace render
