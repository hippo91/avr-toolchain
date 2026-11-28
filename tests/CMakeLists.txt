find_program(SIMAVR_EXECUTABLE
  NAMES simavr
  NO_CACHE
)

if(SIMAVR_EXECUTABLE)
  message(STATUS "SIMAVR found at: ${SIMAVR_EXECUTABLE}")
else()
  message(STATUS "simavr not found; simulator run tests are disabled")
endif()

add_subdirectory(ArduinoUno)
add_subdirectory(attiny84)