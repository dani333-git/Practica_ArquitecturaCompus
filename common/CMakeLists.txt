add_library(common STATIC)

target_sources(common 
    PRIVATE 
        src/vector.cpp
        src/esfera.cpp
        src/cilindro.cpp
        src/material.cpp
        src/scene.cpp
        src/config.cpp
)

target_include_directories(common PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/include)

target_link_libraries(common PUBLIC Microsoft.GSL::GSL TBB::tbb)
