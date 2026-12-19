find_program(SIMAVR_EXECUTABLE
  NAMES simavr
)

find_path(SIMAVR_INCLUDE_DIR
    NAMES sim_avr.h
    HINTS /usr/local/include /usr/include
    PATH_SUFFIXES simavr
)

include(FindPackageHandleStandardArgs)
find_package_handle_standard_args(SimAVR
    REQUIRED_VARS SIMAVR_EXECUTABLE SIMAVR_INCLUDE_DIR
)

if(SimAVR_FOUND AND NOT TARGET SimAVR)
    add_library(SimAVR INTERFACE)
    set_target_properties(SimAVR PROPERTIES
        INTERFACE_INCLUDE_DIRECTORIES "${SIMAVR_INCLUDE_DIR}"
    )
endif()
