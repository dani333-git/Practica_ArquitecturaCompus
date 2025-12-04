/*
 *   Este es el archivo de implementación de la clase vector. Aquí se define
 *   cómo funcionan realmente todas las operaciones matemáticas declaradas en
 *   vector.hpp. Contiene el funcionamiento de cada función: suma, resta, producto
 *   escalar, producto vectorial, normalización, etc.
 **/

// Incluimos la cabecera que hemos declarado previamente
#include "../../common/include/vector.hpp"

#include <cmath>

// Abrimos el modulo para declarar las funciones
namespace render {

  /**
   * @brief Calcula la magnitud (longitud) del vector
   *
   * La magnitud se calcula usando el teorema de Pitágoras en 3D:
   * magnitude = √(x² + y² + z²)
   *
   * @return double La longitud del vector
   */
  double vector::magnitude() const {  // vector indica que es una función de la clase vector
  return std::sqrt((x * x) + (y * y) + (z * z));
  }

  /**
   * @brief Devuelve un vector normalizado (unitario)
   *
   * Un vector normalizado tiene la misma dirección pero longitud = 1.
   * Se calcula dividiendo cada componente por la magnitud del vector.
   * Si el vector tiene magnitud 0, devuelve el vector (0, 0, 0).
   *
   * @return vector Un nuevo vector con longitud 1 en la misma dirección
   */
  vector vector::normalized() const {  // recibe un objeto de vector
    double const mag = magnitude();    // calcula la longuitud del vector
    if (mag == 0.0) {                  // Si tiene longuitud 0, eso es que es el origen
      return vector{0.0, 0.0, 0.0};    // devolvemos el 0 para evitar divisiones por 0
    }
    return vector{x / mag, y / mag, z / mag};  // divide cada coordenada por la longuitud
  }

  /**
   * @brief Calcula el producto escalar (dot product) con otro vector
   *
   * El producto escalar es la suma de los productos de las componentes:
   * dot = x₁·x₂ + y₁·y₂ + z₁·z₂
   *
   * Propiedades:
   * - Si dot = 0: los vectores son perpendiculares (90°)
   * - Si dot > 0: los vectores apuntan en direcciones similares
   * - Si dot < 0: los vectores apuntan en direcciones opuestas
   *
   * @param other El otro vector con el que calcular el producto escalar
   * @return double El resultado del producto escalar
   */
  double vector::dot(vector const & other) const {  // no copia el vector, sino que pasa su
                                                    // dirección
  return (x * other.x) + (y * other.y) + (z * other.z);  // multiplica cada coordenada y las suma
  }

  /**
   * @brief Calcula el producto vectorial (cross product) con otro vector
   *
   * El producto vectorial devuelve un vector PERPENDICULAR a ambos vectores.
   * La dirección sigue la regla de la mano derecha.
   *
   * Fórmula:
   * cross = (y₁·z₂ - z₁·y₂, z₁·x₂ - x₁·z₂, x₁·y₂ - y₁·x₂)
   *
   * Usos:
   * - Calcular normales de superficies (gráficos 3D)
   * - Determinar orientación (izquierda/derecha)
   *
   * @param other El otro vector con el que calcular el producto vectorial
   * @return vector Un nuevo vector perpendicular a ambos
   */
  vector vector::cross(vector const & other) const {
  return vector{(y * other.z) - (z * other.y), (z * other.x) - (x * other.z), (x * other.y) - (y * other.x)};
  }

  /**
   * @brief Operador de suma de vectores
   *
   * Suma dos vectores componente a componente.
   *
   * @param other El vector a sumar
   * @return vector Un nuevo vector resultado de la suma
   */
  vector vector::operator+(vector const & other) const {  // define las sumas
    return vector{x + other.x, y + other.y, z + other.z};
  }

  /**
   * @brief Operador de resta de vectores
   *
   * Resta dos vectores componente a componente.
   *
   * @param other El vector a restar
   * @return vector Un nuevo vector resultado de la resta
   */
  vector vector::operator-(vector const & other) const {
    return vector{x - other.x, y - other.y, z - other.z};
  }

  /**
   * @brief Operador de multiplicación por escalar
   *
   * Multiplica cada componente del vector por un número (escalar).
   * Esto "escala" el vector: lo hace más largo o más corto.
   *
   * @param scalar El número por el que multiplicar
   * @return vector Un nuevo vector escalado
   */
  vector vector::operator*(double scalar) const {
    return vector{x * scalar, y * scalar, z * scalar};
  }

  /**
   * @brief Operador de división por escalar
   *
   * Divide cada componente del vector por un número (escalar).
   * Esto reduce el tamaño del vector.
   *
   * @param scalar El número por el que dividir
   * @return vector Un nuevo vector dividido
   */
  vector vector::operator/(double scalar) const {
    return vector{x / scalar, y / scalar, z / scalar};
  }

  /**
   * @brief Operador de negación unaria
   *
   * Invierte el sentido del vector (cambia el signo de cada componente).
   * El vector resultante apunta en la dirección opuesta.
   *
   * @return vector Un nuevo vector con dirección opuesta
   */
  vector vector::operator-() const {
    return vector{-x, -y, -z};
  }

  /**
   * @brief Operador de multiplicación escalar por la izquierda (función libre)
   *
   * Permite escribir "2 * v" además de "v * 2".
   * Esta función está fuera de la clase (es una función libre del namespace).
   *
   * @param scalar El escalar a multiplicar
   * @param vec El vector a escalar
   * @return vector Un nuevo vector escalado
   */
  vector operator*(double scalar, vector const & vec) {
    return vec * scalar;
  }

}  // namespace render
