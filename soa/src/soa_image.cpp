/*
 * Implementa la clase SoaImage que representa una imagen en memoria
 * utilizando la estructura SOA (Structure of Arrays).
 */

#include "../include/soa_image.hpp"

/**
 * @brief Limita un valor al rango [0.0, 1.0]
 *
 * Esta función es crucial para evitar valores fuera de rango que
 * podrían causar colores incorrectos en la imagen final.
 */
double SoaImage::clamp01(double x) {
  if (x < 0.0) {
    return 0.0;
  }
  if (x > 1.0) {
    return 1.0;
  }
  return x;
}

/**
 * @brief Convierte un valor flotante [0.0, 1.0] a unsigned char [0, 255]
 *
 * Aplica clamp para seguridad y luego escala a rango [0, 255].
 * Usa 255.999 en lugar de 255.0 para asegurar que 1.0 → 255, no 254.
 */
unsigned char SoaImage::float_to_uchar(double val) {
  // Escala de [0.0, 1.0] a [0, 255.999] y trunca a entero
  return static_cast<unsigned char>(255.999 * clamp01(val));
}

/**
 * @brief Constructor que reserva memoria para los tres canales
 *
 * Inicializa los tres vectores con el tamaño necesario.
 * La memoria se reserva de una vez para evitar realocaciones.
 *
 * Estructura en memoria (SOA):
 * red_channel:   [R0, R1, R2, R3, ..., Rn]
 * green_channel: [G0, G1, G2, G3, ..., Gn]
 * blue_channel:  [B0, B1, B2, B3, ..., Bn]
 *
 * Vs. AOS (Array of Structures):
 * pixels: [R0,G0,B0, R1,G1,B1, R2,G2,B2, ...]
 */
SoaImage::SoaImage(int width, int height) : img_width(width), img_height(height) {
  // Calcula el número total de píxeles
  auto const total_pixels = static_cast<size_t>(img_width) * static_cast<size_t>(img_height);

  // Reserva espacio en los tres vectores
  // resize() inicializa todos los valores a 0 (negro)
  red_channel.resize(total_pixels);
  green_channel.resize(total_pixels);
  blue_channel.resize(total_pixels);
}

/**
 * @brief Establece el color de un píxel en las coordenadas (x, y)
 *
 * IMPORTANTE: Manejo de coordenadas Y
 * - El bucle en main itera Y desde (height-1) hasta 0 (top-to-bottom en pantalla)
 * - PPM espera píxeles en orden top-to-bottom (fila 0 = arriba)
 * - Por tanto, invertimos Y: ppm_row = (height - 1) - y
 *
 * Cálculo de índice lineal:
 * index = fila * ancho + columna
 *
 * Ejemplo para imagen 800x600:
 * Píxel (0, 599) -> fila_ppm = 0, índice = 0
 * Píxel (799, 599) -> fila_ppm = 0, índice = 799
 * Píxel (0, 0) -> fila_ppm = 599, índice = 599*800 = 479200
 */
void SoaImage::set_pixel(int x, int y, render::vector const & color) {
  // El bucle 'main' itera 'j' (fila) desde (height-1) hasta 0.
  // La fila (j = height-1) es la fila 0 del PPM (la superior).
  // La fila (j = 0) es la fila (height-1) del PPM (la inferior).

  // Convertimos la fila 'y' (que es 'j') al índice de fila PPM (0-based, top-to-bottom)
  int const ppm_row = (img_height - 1) - y;

  // Calculamos el índice lineal 1D
  auto const index =
      static_cast<size_t>(ppm_row) * static_cast<size_t>(img_width) + static_cast<size_t>(x);

  // Verificación de límites (opcional pero seguro)
  if (index >= red_channel.size()) {
    // Esto no debería pasar si la lógica es correcta
    return;
  }

  // Almacenamos cada componente en su vector correspondiente
  // Esta es la clave de SOA: cada color va a su propio array contiguo
  red_channel[index]   = float_to_uchar(color.get_x());
  green_channel[index] = float_to_uchar(color.get_y());
  blue_channel[index]  = float_to_uchar(color.get_z());
}

/**
 * @brief Guarda la imagen completa en formato PPM (P3 - ASCII)
 *
 * Formato PPM:
 * P3
 * <width> <height>
 * 255
 * R0 G0 B0
 * R1 G1 B1
 * ...
 *
 * Itera sobre todos los píxeles accediendo a los tres vectores
 * simultáneamente. Los datos ya están en el orden correcto gracias
 * al cálculo de índice en set_pixel().
 */
void SoaImage::save_to_ppm(std::ostream & out) const {
  // 1. Escribir la cabecera del formato PPM (P3 = ASCII)
  out << "P3\n" << img_width << ' ' << img_height << "\n255\n";

  // 2. Escribir el cuerpo (los datos de los píxeles)
  auto const total_pixels = static_cast<size_t>(img_width) * static_cast<size_t>(img_height);

  // Iteramos de 0 al final. Los datos ya están en el orden correcto
  // (Fila 0, Fila 1, ...) gracias al cálculo de índice en set_pixel.
  for (size_t i = 0; i < total_pixels; ++i) {
    // Escribimos "R G B\n" tomando un valor de cada vector
    // El cast a int es necesario porque unsigned char se imprime como carácter
    out << static_cast<int>(red_channel[i]) << ' ' << static_cast<int>(green_channel[i]) << ' '
        << static_cast<int>(blue_channel[i]) << '\n';
  }
}
