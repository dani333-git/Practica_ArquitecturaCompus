# Distributed under the OSI-approved BSD 3-Clause License.  See accompanying
# file Copyright.txt or https://cmake.org/licensing for details.

cmake_minimum_required(VERSION 3.5)

file(MAKE_DIRECTORY
  "/mnt/523A6AA23A6A8339/Users/xurso/Documents/uni/3º carrera/arquitectura/render-2025-par-p80-05/out/build/default/_deps/googletest-src"
  "/mnt/523A6AA23A6A8339/Users/xurso/Documents/uni/3º carrera/arquitectura/render-2025-par-p80-05/out/build/default/_deps/googletest-build"
  "/mnt/523A6AA23A6A8339/Users/xurso/Documents/uni/3º carrera/arquitectura/render-2025-par-p80-05/out/build/default/_deps/googletest-subbuild/googletest-populate-prefix"
  "/mnt/523A6AA23A6A8339/Users/xurso/Documents/uni/3º carrera/arquitectura/render-2025-par-p80-05/out/build/default/_deps/googletest-subbuild/googletest-populate-prefix/tmp"
  "/mnt/523A6AA23A6A8339/Users/xurso/Documents/uni/3º carrera/arquitectura/render-2025-par-p80-05/out/build/default/_deps/googletest-subbuild/googletest-populate-prefix/src/googletest-populate-stamp"
  "/mnt/523A6AA23A6A8339/Users/xurso/Documents/uni/3º carrera/arquitectura/render-2025-par-p80-05/out/build/default/_deps/googletest-subbuild/googletest-populate-prefix/src"
  "/mnt/523A6AA23A6A8339/Users/xurso/Documents/uni/3º carrera/arquitectura/render-2025-par-p80-05/out/build/default/_deps/googletest-subbuild/googletest-populate-prefix/src/googletest-populate-stamp"
)

set(configSubDirs Debug)
foreach(subDir IN LISTS configSubDirs)
    file(MAKE_DIRECTORY "/mnt/523A6AA23A6A8339/Users/xurso/Documents/uni/3º carrera/arquitectura/render-2025-par-p80-05/out/build/default/_deps/googletest-subbuild/googletest-populate-prefix/src/googletest-populate-stamp/${subDir}")
endforeach()
if(cfgdir)
  file(MAKE_DIRECTORY "/mnt/523A6AA23A6A8339/Users/xurso/Documents/uni/3º carrera/arquitectura/render-2025-par-p80-05/out/build/default/_deps/googletest-subbuild/googletest-populate-prefix/src/googletest-populate-stamp${cfgdir}") # cfgdir has leading slash
endif()
