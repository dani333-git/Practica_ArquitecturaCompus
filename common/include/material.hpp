/*
*   Define la interfaz abstracta Material y sus implementaciones concretas:
*   - Matte: Material mate con reflexión difusa aleatoria
*   - Metal: Material metálico con reflexión especular y fuzziness opcional
*   - Refractive: Material refractivo que implementa la ley de Snell (vidrio, agua)
 **/

#ifndef RENDER_MATERIAL_HPP
#define RENDER_MATERIAL_HPP

#include "colision_info.hpp"
#include "rayo.hpp"
#include "vector.hpp"
#include <optional>

namespace render {

  // Struct que contiene el resultado de la dispersión (scatter) de un rayo
  struct scatter_result {
    vector atenuacion;     // Color de atenuación (cuánta luz absorbe el material)
    rayo rayo_dispersado;  // Nuevo rayo después de la reflexión/refracción
  };

  // ============================================================================
  // Clase abstracta Material (interfaz)
  // ============================================================================
  class material {
  public:
    virtual ~material() = default;  // Destructor virtual para polimorfismo

    // Constructores de copia y movimiento por defecto
    // Esto sirve para que las clases derivadas puedan usar los constructores
    material()                                 = default;  // Constructor por defecto
    material(material const &)                 = default;  // Constructor de copia
    material(material &&) noexcept             = default;  // Constructor de movimiento
    material & operator=(material const &)     = default;  // Operador de asignación por copia
    material & operator=(material &&) noexcept = default;  // Operador de asignación por movimiento

    // Método virtual puro que debe implementar cada material
    // Calcula cómo se dispersa (refleja/refracta) un rayo al golpear una superficie
    // @param rayo_entrante: el rayo que golpea la superficie
    // @param colision: información sobre el punto de colisión
    // @return std::optional con el resultado de la dispersión, o nullopt si el rayo es absorbido
    [[nodiscard]] virtual std::optional<scatter_result> scatter(
        rayo const & rayo_entrante, colision_info const & colision) const = 0;
  };

  // ============================================================================
  // Clase Matte - Material mate con reflexión difusa
  // ============================================================================
  class matte : public material {
  public:
    // Constructor que recibe el color del material (albedo)
    explicit matte(vector const & albedo) : albedo_{albedo} { }

    // Implementa reflexión difusa aleatoria (reflexión lambertiana)
    [[nodiscard]] std::optional<scatter_result> scatter(
        rayo const & rayo_entrante, colision_info const & colision) const override;

    // Devuelve el color base del material
    [[nodiscard]] vector const & albedo() const { return albedo_; }

  private:
    vector albedo_;  // Color base del material (cuánta luz refleja de cada componente RGB)

    // Genera un vector aleatorio en la superficie de una esfera unitaria
    // Se usa para calcular direcciones de reflexión difusa
    [[nodiscard]] static vector random_in_unit_sphere();
  };

  // ============================================================================
  // Clase Metal - Material metálico con reflexión especular
  // ============================================================================
  class metal : public material {
  public:
    // Constructor que recibe el color del metal y opcionalmente la difusión (fuzziness)
    // @param albedo: color del metal
    // @param fuzziness: difusión de la reflexión (0 = espejo perfecto, >0 = reflexión difusa)
    metal(vector const & albedo, double fuzziness = 0.0)
        : albedo_{albedo}, fuzz_{fuzziness < 1.0 ? fuzziness : 1.0} { }

    // Implementa reflexión especular (como un espejo) con difusión opcional
    [[nodiscard]] std::optional<scatter_result> scatter(
        rayo const & rayo_entrante, colision_info const & colision) const override;

    // Devuelve el color base del material
    [[nodiscard]] vector const & albedo() const { return albedo_; }

  private:
    vector albedo_;  // Color del metal
    double fuzz_;    // Difusión de la reflexión (0 = espejo perfecto)

    // Calcula el vector reflejado de una dirección respecto a una normal
    // @param v: vector de dirección a reflejar
    // @param n: normal de la superficie
    // @return vector reflejado
    [[nodiscard]] static vector reflect(vector const & v, vector const & n);

    // Genera un vector aleatorio en la superficie de una esfera unitaria
    [[nodiscard]] static vector random_in_unit_sphere();
  };

  // ============================================================================
  // Clase Refractive - Material refractivo (vidrio, agua)
  // ============================================================================
  class refractive : public material {
  public:
    // Constructor que recibe el índice de refracción del material
    // Ejemplos: vidrio ≈ 1.5, agua ≈ 1.33, diamante ≈ 2.4
    explicit refractive(double indice_refraccion) : ir_{indice_refraccion} { }

    // Implementa refracción usando la ley de Snell, con reflexión de Fresnel
    [[nodiscard]] std::optional<scatter_result> scatter(
        rayo const & rayo_entrante, colision_info const & colision) const override;

  private:
    double ir_;  // Índice de refracción del material

    // Calcula el vector reflejado
    [[nodiscard]] static vector reflect(vector const & v, vector const & n);

    // Calcula el vector refractado usando la ley de Snell
    // @param uv: dirección del rayo entrante (normalizado)
    // @param n: normal de la superficie
    // @param etai_over_etat: razón de índices de refracción (n1/n2)
    // @return vector refractado, o nullopt si hay reflexión total interna
    [[nodiscard]] static std::optional<vector> refract(vector const & uv, vector const & n,
                                                       double etai_over_etat);

    // Aproximación de Schlick para la reflectancia de Fresnel
    // Calcula la probabilidad de reflexión vs refracción según el ángulo
    [[nodiscard]] static double reflectance(double cosine, double ref_idx);

    // Genera un número aleatorio entre 0 y 1
    [[nodiscard]] static double random_double();
  };

}  // namespace render

#endif
