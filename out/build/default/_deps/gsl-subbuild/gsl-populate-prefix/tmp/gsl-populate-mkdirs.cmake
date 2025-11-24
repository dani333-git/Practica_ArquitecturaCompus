# Distributed under the OSI-approved BSD 3-Clause License.  See accompanying
# file LICENSE.rst or https://cmake.org/licensing for details.

cmake_minimum_required(VERSION ${CMAKE_VERSION}) # this file comes with cmake

# If CMAKE_DISABLE_SOURCE_CHANGES is set to true and the source directory is an
# existing directory in our source tree, calling file(MAKE_DIRECTORY) on it
# would cause a fatal error, even though it would be a no-op.
if(NOT EXISTS "/workspace/out/build/default/_deps/gsl-src")
  file(MAKE_DIRECTORY "/workspace/out/build/default/_deps/gsl-src")
endif()
file(MAKE_DIRECTORY
  "/workspace/out/build/default/_deps/gsl-build"
  "/workspace/out/build/default/_deps/gsl-subbuild/gsl-populate-prefix"
  "/workspace/out/build/default/_deps/gsl-subbuild/gsl-populate-prefix/tmp"
  "/workspace/out/build/default/_deps/gsl-subbuild/gsl-populate-prefix/src/gsl-populate-stamp"
  "/workspace/out/build/default/_deps/gsl-subbuild/gsl-populate-prefix/src"
  "/workspace/out/build/default/_deps/gsl-subbuild/gsl-populate-prefix/src/gsl-populate-stamp"
)

set(configSubDirs Debug)
foreach(subDir IN LISTS configSubDirs)
    file(MAKE_DIRECTORY "/workspace/out/build/default/_deps/gsl-subbuild/gsl-populate-prefix/src/gsl-populate-stamp/${subDir}")
endforeach()
if(cfgdir)
  file(MAKE_DIRECTORY "/workspace/out/build/default/_deps/gsl-subbuild/gsl-populate-prefix/src/gsl-populate-stamp${cfgdir}") # cfgdir has leading slash
endif()
