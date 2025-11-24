# Distributed under the OSI-approved BSD 3-Clause License.  See accompanying
# file Copyright.txt or https://cmake.org/licensing for details.

cmake_minimum_required(VERSION 3.5)

file(MAKE_DIRECTORY
  "/mnt/523A6AA23A6A8339/Users/xurso/Documents/uni/3º carrera/arquitectura/practica_1/render-2025-a-m80-05/build/_deps/gsl-src"
  "/mnt/523A6AA23A6A8339/Users/xurso/Documents/uni/3º carrera/arquitectura/practica_1/render-2025-a-m80-05/build/_deps/gsl-build"
  "/mnt/523A6AA23A6A8339/Users/xurso/Documents/uni/3º carrera/arquitectura/practica_1/render-2025-a-m80-05/build/_deps/gsl-subbuild/gsl-populate-prefix"
  "/mnt/523A6AA23A6A8339/Users/xurso/Documents/uni/3º carrera/arquitectura/practica_1/render-2025-a-m80-05/build/_deps/gsl-subbuild/gsl-populate-prefix/tmp"
  "/mnt/523A6AA23A6A8339/Users/xurso/Documents/uni/3º carrera/arquitectura/practica_1/render-2025-a-m80-05/build/_deps/gsl-subbuild/gsl-populate-prefix/src/gsl-populate-stamp"
  "/mnt/523A6AA23A6A8339/Users/xurso/Documents/uni/3º carrera/arquitectura/practica_1/render-2025-a-m80-05/build/_deps/gsl-subbuild/gsl-populate-prefix/src"
  "/mnt/523A6AA23A6A8339/Users/xurso/Documents/uni/3º carrera/arquitectura/practica_1/render-2025-a-m80-05/build/_deps/gsl-subbuild/gsl-populate-prefix/src/gsl-populate-stamp"
)

set(configSubDirs )
foreach(subDir IN LISTS configSubDirs)
    file(MAKE_DIRECTORY "/mnt/523A6AA23A6A8339/Users/xurso/Documents/uni/3º carrera/arquitectura/practica_1/render-2025-a-m80-05/build/_deps/gsl-subbuild/gsl-populate-prefix/src/gsl-populate-stamp/${subDir}")
endforeach()
if(cfgdir)
  file(MAKE_DIRECTORY "/mnt/523A6AA23A6A8339/Users/xurso/Documents/uni/3º carrera/arquitectura/practica_1/render-2025-a-m80-05/build/_deps/gsl-subbuild/gsl-populate-prefix/src/gsl-populate-stamp${cfgdir}") # cfgdir has leading slash
endif()
