cmake_minimum_required(VERSION 3.21)

find_package(AvrToolchain REQUIRED)
avr_init()
avr_select_board(ArduinoUno)

# Largely inspired from https://www.kuon.ch/post/2018-07-11-avr-cmake/
# Project name
project("Atmega328p blink test" VERSION 1.0.0 LANGUAGES C)

set(CMAKE_VERBOSE_MAKEFILE ON)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

set(CMAKE_C_STANDARD 11)
set(CMAKE_C_STANDARD_REQUIRED ON)

set(CMAKE_MODULE_PATH "${CMAKE_SOURCE_DIR}/../../../cmake" ${CMAKE_MODULE_PATH})
find_package(SimAVR REQUIRED)

set(exe_name "TestArduinoUnoCompact")
add_executable(${exe_name})
target_sources(${exe_name} PRIVATE blink.c)
target_link_libraries(${exe_name} PRIVATE AvrToolchain::CompactABI SimAVR)
# Keep simavr's VCD metadata section from being removed by --gc-sections.
target_link_options(${exe_name} PRIVATE "LINKER:--undefined=_mytrace")

set(exe_name "TestArduinoUno")
add_executable(${exe_name})
target_sources(${exe_name} PRIVATE blink.c)
target_link_libraries(${exe_name} PRIVATE SimAVR)
target_link_options(${exe_name} PRIVATE "LINKER:--undefined=_mytrace")