/*
 * Este es el archvio cabecera, sirve para declarar que funciones y clases existen, pero no para
 * explicar su funcionamiento. Se podría declarar jutno al resto del codigo en el .cpp, pero lo
 * hacemos aqui para que funcione más rápido, por organización del código y por reutilización del
 * código.
 **/

// Lo define en caso de no estar definido previamente, en caso de haberse definido previamente,
// entonces ya no se vuelve a hacer, ya que salta directamente al endif
#ifndef RENDER_VECTOR_HPP
#define RENDER_VECTOR_HPP

#include <cmath>

/*
Aqui usamos un namespace, que es una carpeta o etiqueta para organizar el código, ya que nos permite
en caso de tener dos clases llamdadas vector poder diferenciarlas. Por ejemplo si tenemos la clase
vector en render y std poder distinguirlas cuando las llamamos

namespace render {
    class vector { ... };  // Vector 3D para gráficos
}

namespace std {
    class vector { ... };  // Lista dinámica de la biblioteca estándar
}


render::vector punto(1, 2, 3);    // Tu vector 3D
std::vector<int> lista = {1,2,3};
*/
namespace render {

  // Define la clase
  class vector {
    // Hacemos la clase pública
  public:
    // Constructor por defecto (inicializa a 0,0,0)
    vector() : x{0.0}, y{0.0}, z{0.0} { }

    // Llamamos al constructor de la calse, vamos a inicializar x, y y z, que
    //  reciben los parametros cx, cy y cz
    vector(double cx, double cy, double cz) : x{cx}, y{cy}, z{cz} { }

    // Son como los getters y setters de python
    // Const: promete no moficar el objeto
    // [[nodiscard]]: avisa en caso de que no usemos el resultado
    [[nodiscard]] double get_x() const { return x; }

    [[nodiscard]] double get_y() const { return y; }

    [[nodiscard]] double get_z() const { return z; }

    // Declaramos la función para usarla posteriormente
    [[nodiscard]] double magnitude() const;

    // Normalización (devuelve un vector unitario)
    [[nodiscard]] vector normalized() const;

    // Producto escalar (dot product)
    [[nodiscard]] double dot(vector const & other) const;

    // Producto vectorial (cross product)
    [[nodiscard]] vector cross(vector const & other) const;

    /* Declaramos los operadores aritmetricos para poder usar
    v1 + v2 en vez de v1.sumar(v2).
    Por ejemplo, declarar operator+ es como declarar un __add__ en python*/
    vector operator+(vector const & other) const;  //__add__
    vector operator-(vector const & other) const;  //__sub__
    vector operator*(double scalar) const;         //__mul__
    vector operator/(double scalar) const;         //__truediv__

    // Operador unario negación
    vector operator-() const;  //__neg__

    // Hacemos que x, y y z sean accesibles solo dentro de la calse
  private:
    double x, y, z;
  };

  // Operador de multiplicación escalar por la izquierda
  vector operator*(double scalar, vector const & vec);

}  // namespace render

#endif
