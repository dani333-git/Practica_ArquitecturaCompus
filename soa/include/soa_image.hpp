#pragma once

#include <ostream>  // Para std::ostream
#include <vector>   // Para std::vector

// Incluimos vector.hpp de common para poder usar render::vector
#include "../../common/include/vector.hpp"

/**
 * @class SoaImage
 * @brief Almacena una imagen en memoria usando la estrategia Structure of Arrays (SOA).
 *
 * Mantiene tres vectores separados: uno para todos los componentes Rojos,
 * uno para todos los Verdes y uno para todos los Azules.
 *
 * Ventajas de SOA:
 * - Mejor localidad de caché (todos los datos del mismo color juntos)
 * - Preparado para vectorización SIMD
 * - Menor fragmentación de memoria
 */
class SoaImage {
public:
  /**
   * @brief Constructor que inicializa una imagen vacía de tamaño específico.
   * @param width Anchura de la imagen en píxeles.
   * @param height Altura de la imagen en píxeles.
   */
  SoaImage(int width, int height);

  /**
   * @brief Establece el color de un píxel específico.
   *
   * Convierte el color de flotante [0,1] a entero [0,255] y lo
   * almacena en el índice correcto dentro de los 3 vectores de canal.
   *
   * @param x Coordenada X (columna) del píxel.
   * @param y Coordenada Y (fila) del píxel (tal como viene del bucle main).
   * @param color El color (RGB) como un render::vector en rango [0.0, 1.0].
   */
  void set_pixel(int x, int y, render::vector const & color);

  /**
   * @brief Guarda la imagen completa en un stream de salida en formato PPM (P3).
   *
   * Escribe la cabecera PPM y luego itera sobre los 3 vectores
   * simultáneamente para escribir los datos de los píxeles en formato "R G B\n".
   *
   * @param out El stream de salida (ej. un std::ofstream) donde se escribirá.
   */
  void save_to_ppm(std::ostream & out) const;

private:
  int img_width;
  int img_height;

  // Los 3 vectores que definen la Structure of Arrays
  // SOA: Todos los rojos juntos, todos los verdes juntos, todos los azules juntos
  std::vector<unsigned char> red_channel;
  std::vector<unsigned char> green_channel;
  std::vector<unsigned char> blue_channel;

  /**
   * @brief Función de utilidad para convertir de flotante [0,1] a uchar [0,255]
   * aplicando clamp (limitación de rango).
   * @param val Valor flotante en rango [0,1].
   * @return Valor uchar en rango [0,255].
   */
  static unsigned char float_to_uchar(double val);

  /**
   * @brief Función de utilidad para limitar un valor al rango [0.0, 1.0].
   * @param x Valor a limitar.
   * @return Valor limitado.
   */
  static double clamp01(double x);
};
