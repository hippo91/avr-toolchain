# AVR Toolchain

This project provides a CMake toolchain for cross-compiling AVR microcontroller projects. It currently includes board profiles for the Arduino Uno (`ArduinoUno`) and ATtiny84 (`attiny84`).

## Requirements

- CMake 3.21 or newer.
- AVR GCC with `avr-gcc`; `avr-g++` is only needed for projects that enable C++.
- Optional for simulator tests: `simavr`. Simulator run tests are skipped if it is not found.

The AVR GCC installation prefix is the directory containing `bin/avr-gcc` (for example, `/usr`).

## Installation

Clone the repository and configure it with an installation prefix and the AVR GCC installation prefix:

```sh
git clone https://github.com/hippo91/avr-toolchain.git
cd avr-toolchain
cmake -S . -B build \
   -DCMAKE_INSTALL_PREFIX=/usr/local \
   -DAVR_TOOLCHAIN_PREFIX=/path/to/avr/gcc
cmake --install build
```

This repository does not build a library or executable, so `cmake --build` is not needed. Configuration generates the toolchain file, and installation places it and the CMake package files under `${CMAKE_INSTALL_LIBDIR}/AvrToolchain/cmake` (typically `/usr/local/lib/AvrToolchain/cmake`). The configured install prefix is also used as `CMAKE_STAGING_PREFIX` by AVR projects using this toolchain.

If `AVR_TOOLCHAIN_PREFIX` is omitted, configuration searches for `avr-gcc` using the `AVR_TOOLCHAIN_PATH` and `AVR_SYSROOT` environment variables, `CMAKE_PREFIX_PATH`, the system `PATH`, and common prefixes such as `/usr`, `/usr/local`, and `/opt/avr`. `CMAKE_SYSROOT` is separate and should only be set when you have an actual target sysroot; it is not an AVR GCC installation prefix. For example, set one of these environment variables to the AVR GCC installation prefix before configuring:

```sh
export AVR_SYSROOT=/path/to/avr/gcc
cmake -S . -B build -DCMAKE_INSTALL_PREFIX=/usr/local
```

`AVR_TOOLCHAIN_PATH` is an environment variable used only to locate AVR GCC while configuring this repository. In downstream projects, the package's `AVR_TOOLCHAIN_FILE` CMake variable identifies the generated toolchain file; `avr_init()` sets `CMAKE_TOOLCHAIN_FILE` from it.

## Usage

The package is installed in a project-specific CMake directory. Pass that directory as `AvrToolchain_DIR` when configuring a downstream project. The path below assumes the default `lib` install directory; adjust it if `CMAKE_INSTALL_LIBDIR` was customized.

For an Arduino Uno project, use this ordering in `CMakeLists.txt`: initialize the toolchain and select the board before calling `project()`.

```cmake
cmake_minimum_required(VERSION 3.21)

find_package(AvrToolchain REQUIRED)
avr_init()
avr_select_board(ArduinoUno)

project(MyAvrProject LANGUAGES C CXX)

add_executable(myapp main.c)
```

Use `LANGUAGES C` instead if the project is C-only. Projects enabling `CXX` require `avr-g++` in the AVR toolchain prefix.

If the project discovers AVR dependencies with CMake, set `CMAKE_FIND_ROOT_PATH` to their target root, for example `-DCMAKE_FIND_ROOT_PATH=/path/to/avr/dependencies`. This controls CMake's dependency searches without changing compiler flags. Set `CMAKE_SYSROOT` only when you have an actual compiler sysroot; it also passes `--sysroot` to the compiler. With neither root configured, CMake won't fall back to host libraries, headers, or packages.

Configure and build it with:

```sh
cmake -S /path/to/MyAvrProject -B /path/to/MyAvrProject/build \
   -DAvrToolchain_DIR=/usr/local/lib/AvrToolchain/cmake
cmake --build /path/to/MyAvrProject/build
```

The Arduino Uno profile defaults to `MCU=atmega328p`, `F_CPU=16000000UL`, and `BAUD=9600`. The ATtiny84 profile defaults to `MCU=attiny84`, `F_CPU=20000000UL`, and `BAUD=9600`. Override the cache variables at configure time when needed, for example:

```sh
cmake -S /path/to/MyAvrProject -B /path/to/MyAvrProject/build \
   -DAvrToolchain_DIR=/usr/local/lib/AvrToolchain/cmake \
   -DF_CPU=8000000UL \
   -DBAUD=115200
```

`avr_select_board()` accepts the case-sensitive names `ArduinoUno` and `attiny84`; it reports an error for other names. Use a separate build directory for each board selection because board settings are cached by CMake.

When changing `MCU` from the selected board's default, verify that the device is supported by your AVR GCC installation and that the board-specific settings are appropriate. The `MCU` setting controls the compiler and linker `-mmcu` options.

## Compact ABI interface

Layout-changing compiler flags are opt-in. Projects that need AVR's compact conventions can enable them by linking the `AvrToolchain::CompactABI` interface target:

```cmake
add_executable(myapp main.c)
target_link_libraries(myapp PRIVATE AvrToolchain::CompactABI)
```

The interface applies these AVR-oriented compiler options to the linked target and CMake-built targets that inherit it:

- `-funsigned-char`: makes plain `char` unsigned.
- `-funsigned-bitfields`: makes bitfields unsigned by default.
- `-fpack-struct`: removes structure alignment padding.
- `-fshort-enums`: uses the smallest integer type that can represent each enum's values.

These flags change data layout and type semantics. Source-built libraries should use the interface consistently, and prebuilt libraries or objects must have been compiled with compatible settings. The interface target does not change the ABI of prebuilt binaries.

## Troubleshooting

- **AVR toolchain not found:** Set `AVR_TOOLCHAIN_PREFIX` to the AVR GCC installation prefix, or set `AVR_TOOLCHAIN_PATH` or `AVR_SYSROOT` in the environment. The prefix should contain `bin/avr-gcc`.
- **`find_package` cannot find `AvrToolchain`:** Set `AvrToolchain_DIR` to the installed `AvrToolchain/cmake` directory, such as `/usr/local/lib/AvrToolchain/cmake`.
- **Pointer-size check fails:** This toolchain requires an AVR compiler that reports 2-byte pointers. Check that `AVR_TOOLCHAIN_PREFIX` points to the intended AVR GCC installation and that its compiler can compile and link test programs.

## Files

- `AvrToolchainConfig.cmake`: CMake package entry point and board-selection helpers.
- `ArduinoUnoConfig.cmake`: Configuration for the Arduino Uno board.
- `attiny84Config.cmake`: Configuration for the ATtiny84 board.
- `avr-toolchain.cmake.in`: Template for the toolchain file.

## License

This project is licensed under the MIT License. See the LICENSE file for details.
