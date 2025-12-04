set(COMMON_SRC_FILES 
  # AoS no tiene archivos separados, usa las clases de common
)

set(CURRENT_DIR_SRC_FILES 
  "${CMAKE_CURRENT_SOURCE_DIR}/test_aos_basic.cpp"
)

add_unit_test_target(
  TARGET_NAME utaos
  SOURCE_FILES ${COMMON_SRC_FILES} ${CURRENT_DIR_SRC_FILES}
  LIBRARY_FILTER aos
  COVERAGE_DIR coverage-aos
  LIBRARY_TO_LINK common
)
