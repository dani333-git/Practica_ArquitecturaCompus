/**
 * Estructura colision_info que almacena la información de una colisión entre un rayo y un objeto.
 **/

#ifndef RENDER_COLISION_INFO_HPP  // Guardas de inclusion que evitan que el archivo se incluya mas de una vez
#define RENDER_COLISION_INFO_HPP

#include "rayo.hpp"    // Incluimos el archivo de cabecera rayo.hpp para el tipo rayo
#include "vector.hpp"  // Incluimos el archivo de cabecera vector.hpp
#include <memory>      // Para usar std::shared_ptr

namespace render {  // Creamos un espacio de nombres llamado render

  // Declaración adelantada de la clase material
  class material;

  struct colision_info {  // Definimos una estructura para la información de colisión
    double
        t;  // longitud del rayo hasta el punto de interseccion, que viene dada por el valor lambda
    vector punto;  // Guarda el punto de impacto. Se obtiene normalmente con punto = rayo.at(t)

    // para la interseccion con la esfera es n =(I-C)/r y para el cilindro es n = (I-C)
    // perpendicular a "a"
    vector normal;  // Guarda el vector normalizado que indica la direccion perpendicular a la
                    // superficie en el punto de colision

    bool cara_frontal;  // Indica si el rayo golpea el interior o el exterior
                        // Si cara_frontal es verdadero, significa que el rayo golpea la cara
                        // frontal de la superficie Si el producto escalar de la direccion del rayo
                        // 'dr' y el vector normal 'n' es negativo, el sentido es hacia fuera

    std::shared_ptr<material> mat;  // Puntero al material del objeto golpeado

    // Determina si el rayo golpea la cara frontal o la cara trasera de la superficie y ajusta la
    // normal para que apunte hacia donde viene el rayo const rayo& r contiene el origen y direccion
    // del rayo const vector& outward_normal contiene la normal exterior de la superficie en el
    // punto de interseccion
    void set_cara_normal(rayo const & r, vector const & outward_normal) {
      // Calcula el producto escalar entre la direccion del rayo y la normal exterior
      // Si el producto < 0, el rayo viene desde fuera y golpea la cara frontal
      // Si el producto > 0, el rayo viene desde dentro y golpea la cara trasera
      // outward_normal es un vector normal que apunta hacia afuera de la superficie
      cara_frontal = (r.direccion().dot(outward_normal) < 0);
      // Ajusta la normal para que apunte hacia donde viene el rayo
      // Si es cara frontal, la normal se deja como esta, de lo contrario, se invierte
      normal = cara_frontal ? outward_normal : -outward_normal;
    }
  };

}  // namespace render

#endif

/*Esfera con rayo desde afuera (cara frontal):
    rayo →  ● superficie
           ↑ normal (hacia afuera)
    dot < 0 → cara_frontal = true → normal queda igual

Esfera con rayo desde adentro (cara trasera):
           ● superficie  ← rayo
           ↑ normal (hacia afuera)
    dot > 0 → cara_frontal = false → normal se invierte*/
