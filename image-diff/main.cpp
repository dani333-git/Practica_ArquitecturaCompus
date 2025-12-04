#include "image_diff.hpp"
#include <iostream>

void print_usage(const char* program_name) {
    std::cerr << "Uso: " << program_name << " <imagen1.ppm> <imagen2.ppm>\n";
}

int main(int argc, char* argv[]) {
    // Verificar que se proporcionaron los argumentos correctos
    if (argc != 3) {
        print_usage(argv[0]);
        return 1;
    }


    // 1. Cargar las dos imágenes PPM desde los argumentos
    std::vector<render::Rgb8> imagen1_pixels;
    std::vector<render::Rgb8> imagen2_pixels;
    std::size_t width1, height1, width2, height2;

    bool success1 = render::load_ppm(argv[1], imagen1_pixels, width1, height1);
    bool success2 = render::load_ppm(argv[2], imagen2_pixels, width2, height2);

    if (!success1 || !success2) {
        std::cerr << "Error: No se pudieron cargar las imágenes\n";
        if (!success1) std::cerr << "No se pudo cargar: " << argv[1] << "\n";
        if (!success2) std::cerr << "No se pudo cargar: " << argv[2] << "\n";
        return 1;
    }

    // Verificar que las imágenes tienen el mismo tamaño
    if (width1 != width2 || height1 != height2) {
        std::cerr << "Error: Las imágenes tienen diferentes dimensiones\n";
        std::cerr << argv[1] << ": " << width1 << "x" << height1 << "\n";
        std::cerr << argv[2] << ": " << width2 << "x" << height2 << "\n";
        return 1;
    }

    // 2. Calcular la diferencia
    render::ImageDifference diferencia;
    bool success = render::compute_difference(
        std::span(imagen1_pixels), 
        std::span(imagen2_pixels), 
        diferencia
    );

    if (success) {
        std::cout << "Comparando imágenes:\n";
        std::cout << "Imagen 1: " << argv[1] << " (" << width1 << "x" << height1 << ")\n";
        std::cout << "Imagen 2: " << argv[2] << " (" << width2 << "x" << height2 << ")\n\n";
        
        std::cout << "Resultados:\n";
        std::cout << "Diferencia máxima: " << diferencia.max_difference << "\n";
        std::cout << "RMSE: " << diferencia.rmse << "\n";
        
        bool aceptable = render::is_within_thresholds(diferencia);
        std::cout << "Diferencia aceptable: " << (aceptable ? "Sí" : "No") << "\n";
    } else {
        std::cerr << "Error al calcular la diferencia entre las imágenes\n";
        return 1;
    }

    return 0;
}
