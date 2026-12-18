set(PLATFORM_TEST_DIR ${CMAKE_BINARY_DIR}/tests/ArduinoUno)
set(PLATFORM_TEST_INSTALL_DIR ${PLATFORM_TEST_DIR}/toolchain_install)
set(PLATFORM_TEST_PROJECT_BUILD_DIR ${PLATFORM_TEST_DIR}/test_project_build)
file(MAKE_DIRECTORY ${PLATFORM_TEST_INSTALL_DIR})
file(MAKE_DIRECTORY ${PLATFORM_TEST_PROJECT_BUILD_DIR})

add_test(
  NAME ArduinoUnoInstallTest
  COMMAND "${CMAKE_COMMAND}" --install "${CMAKE_BINARY_DIR}"
          --prefix "${PLATFORM_TEST_INSTALL_DIR}"
)

add_test(
  NAME ArduinoUnoConfigurationTest
  COMMAND ${CMAKE_COMMAND} "-DCMAKE_PREFIX_PATH=${PLATFORM_TEST_INSTALL_DIR}/${CMAKE_INSTALL_LIBDIR}/AvrToolchain/cmake" -S ${CMAKE_CURRENT_SOURCE_DIR}/TestProject -B ${PLATFORM_TEST_PROJECT_BUILD_DIR}
)

set_tests_properties(ArduinoUnoInstallTest PROPERTIES FIXTURES_SETUP ArduinoUnoPackage)
set_tests_properties(
  ArduinoUnoConfigurationTest
  PROPERTIES
    FIXTURES_REQUIRED ArduinoUnoPackage
    FIXTURES_SETUP ArduinoUnoConfigured
)

add_test(
  NAME ArduinoUnoBuildTest
  COMMAND ${CMAKE_COMMAND} --build .
  WORKING_DIRECTORY ${PLATFORM_TEST_PROJECT_BUILD_DIR}
)

add_test(
  NAME ArduinoUnoCompactBinaryTest
  COMMAND bash "-c" "file ${PLATFORM_TEST_PROJECT_BUILD_DIR}/TestArduinoUnoCompact | grep 'Atmel AVR 8-bit'"
  WORKING_DIRECTORY ${PLATFORM_TEST_PROJECT_BUILD_DIR}
)

add_test(
  NAME ArduinoUnoBinaryTest
  COMMAND bash "-c" "file ${PLATFORM_TEST_PROJECT_BUILD_DIR}/TestArduinoUno | grep 'Atmel AVR 8-bit'"
  WORKING_DIRECTORY ${PLATFORM_TEST_PROJECT_BUILD_DIR}
)

set_tests_properties(
  ArduinoUnoBuildTest
  PROPERTIES
    FIXTURES_REQUIRED ArduinoUnoConfigured
    FIXTURES_SETUP ArduinoUnoBuilt
)
set_tests_properties(ArduinoUnoCompactBinaryTest
  PROPERTIES
    FIXTURES_REQUIRED ArduinoUnoBuilt
)
set_tests_properties(ArduinoUnoBinaryTest
  PROPERTIES
    FIXTURES_REQUIRED ArduinoUnoBuilt
)

set(CMAKE_MODULE_PATH "${CMAKE_SOURCE_DIR}/cmake" ${CMAKE_MODULE_PATH})
find_package(SimAVR)
# Simavr executable is required for the run tests

if(SIMAVR_EXECUTABLE)
  configure_file(
    ${CMAKE_CURRENT_LIST_DIR}/test_wrapper.sh.in
    ${PLATFORM_TEST_PROJECT_BUILD_DIR}/test_wrapper.sh
    @ONLY)

  add_test(
    NAME ArduinoUnoCompactRunTest
    COMMAND bash "${PLATFORM_TEST_PROJECT_BUILD_DIR}/test_wrapper.sh" "--test-exe" "${PLATFORM_TEST_PROJECT_BUILD_DIR}/TestArduinoUnoCompact"
  )
  add_test(
    NAME ArduinoUnoRunTest
    COMMAND bash "${PLATFORM_TEST_PROJECT_BUILD_DIR}/test_wrapper.sh" "--test-exe" "${PLATFORM_TEST_PROJECT_BUILD_DIR}/TestArduinoUno"
  )

  set_tests_properties(ArduinoUnoCompactRunTest ArduinoUnoRunTest
    PROPERTIES
      PASS_REGULAR_EXPRESSION "SIMAVR: IOPORT @0x2b<-0x0\n\nSIMAVR: IOPORT @0x2b<-0x8"
  )
  set_tests_properties(ArduinoUnoCompactRunTest ArduinoUnoRunTest  PROPERTIES FIXTURES_REQUIRED ArduinoUnoBuilt)
endif()