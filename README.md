# AVR Toolchain

This project provides a CMake toolchain for cross-compiling AVR microcontroller projects. It currently includes board profiles for the Arduino Uno (`ArduinoUno`) and ATtiny84 (`attiny84`).

## Requirements

- CMake 3.21 or newer.
- AVR GCC with `avr-gcc`; `avr-g++` is only needed for projects that enable C++.
- `avr-objcopy` for HEX generation and `avrdude` for firmware upload.
- `avr-strip` for binary size reduction.
- `avr-size` for binary size computation.
- Optional for simulator tests: `simavr`. Simulator run tests are skipped if it is not found.

The AVR GCC installation prefix is the directory containing `bin/avr-gcc` (for example, `/usr`).

## Installation

Clone the repository and configure it with an installation prefix and the AVR GCC installation prefix:

```sh
git clone https://github.com/hippo91/avr-toolchain.git
cd avr-toolchain
cmake -S . -B build -DCMAKE_INSTALL_PREFIX=/usr/local 
cmake --install build
```

This repository does not build a library or executable, so `cmake --build` is not needed. Configuration generates the toolchain file, and installation places it and the CMake package files under `${CMAKE_INSTALL_LIBDIR}/AvrToolchain/cmake` (typically `/usr/local/lib/AvrToolchain/cmake`). The configured install prefix is also used as `CMAKE_STAGING_PREFIX` by AVR projects using this toolchain.

Configuration searches for `avr-gcc` using the `AVR_TOOLCHAIN_PATH` and `AVR_SYSROOT` environment variables, `CMAKE_PREFIX_PATH`, the system `PATH`, and common prefixes such as `/usr`, `/usr/local`, and `/opt/avr`. For example, set one of these environment variables to the AVR GCC installation prefix before configuring:

```sh
export AVR_SYSROOT=/path/to/avr/gcc
cmake -S . -B build -DCMAKE_INSTALL_PREFIX=/usr/local
```

`AVR_TOOLCHAIN_PREFIX` variable, pointing to `avr-gcc` installation path, can also be passed as an argument to the configuration step:

```sh
cmake -S . -DAVR_TOOLCHAIN_PREFIX=/path/to/avr/gcc -B build -DCMAKE_INSTALL_PREFIX=/usr/local 
```

In downstream projects, the package's `AVR_TOOLCHAIN_FILE` CMake variable identifies the generated toolchain file; `avr_init()` sets `CMAKE_TOOLCHAIN_FILE` from it.

## Usage

The package is installed in a project-specific CMake directory. Pass that directory with `CMAKE_PREFIX_PATH` when configuring a downstream project. The path below assumes the default `lib` install directory; adjust it if `CMAKE_INSTALL_LIBDIR` was customized.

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

### Board profiles

| Board | Board name | `MCU` | Default `F_CPU` | Default `BAUD` |
|---|---|---|---:|---:|
| Arduino Uno | `ArduinoUno` | `atmega328p` | `16000000UL` | `9600` |
| ATtiny84 | `attiny84` | `attiny84` | `20000000UL` | `9600` |

`avr_select_board()` accepts the case-sensitive names `ArduinoUno` and `attiny84`; it reports an error for other names. Use a separate build directory for each board selection because board settings are cached by CMake.

When changing `MCU` from the selected board's default, verify that the device is supported by your AVR GCC installation and that the board-specific settings are appropriate. The `MCU` setting controls the compiler and linker `-mmcu` options.

If the project discovers AVR dependencies with CMake, set `CMAKE_FIND_ROOT_PATH` to their target root, for example `-DCMAKE_FIND_ROOT_PATH=/path/to/avr/dependencies`. This controls CMake's dependency searches without changing compiler flags. Set `CMAKE_SYSROOT` only when you have an actual compiler sysroot; it also passes `--sysroot` to the compiler. With neither root configured, CMake won't fall back to host libraries, headers, or packages.

Configure and build it with:

```sh
cmake -S /path/to/MyAvrProject -B /path/to/MyAvrProject/build \
   -DCMAKE_PREFIX_PATH=/usr/local/lib/AvrToolchain/cmake
cmake --build /path/to/MyAvrProject/build
```

The Arduino Uno profile defaults to `MCU=atmega328p`, `F_CPU=16000000UL`, and `BAUD=9600`. The ATtiny84 profile defaults to `MCU=attiny84`, `F_CPU=20000000UL`, and `BAUD=9600`. Override the cache variables at configure time when needed, for example:

```sh
cmake -S /path/to/MyAvrProject -B /path/to/MyAvrProject/build \
   -DCMAKE_PREFIX_PATH=/usr/local/lib/AvrToolchain/cmake \
   -DF_CPU=8000000UL \
   -DBAUD=115200
```

## HEX generation and firmware upload

HEX generation and upload are opt-in. Register HEX generation for an executable, then register a target-specific upload target:

```cmake
add_executable(myapp main.c)

avr_hexify_target(myapp)
avr_register_upload_target(myapp)
```

The first call makes `myapp` generate `myapp.hex` as a post-build step. The second call creates `upload-myapp`. `avr_register_upload_target()` requires the HEX step to be registered first.

Configure the serial device from the downstream project or command line:

```sh
cmake -S /path/to/MyAvrProject -B /path/to/MyAvrProject/build \
   -DCMAKE_PREFIX_PATH=/usr/local/lib/AvrToolchain/cmake \
   -DSERIAL_PORT=/dev/ttyACM0

cmake --build /path/to/MyAvrProject/build --target upload-myapp
```

`SERIAL_PORT` belongs to the host machine and therefore is not defined by the board profiles or the installed toolchain. Typical values include `/dev/ttyACM0` on Linux, `/dev/cu.usbmodem...` on macOS, and `COM3` on Windows. Passing the wrong or unset port is reported as a configuration or avrdude error.

The upload target builds `myapp` and generates `myapp.hex` before invoking avrdude. EEPROM data is not included in the generated flash HEX because the conversion uses `-R .eeprom`.

## Utility targets

Strip the binary or print its size after linking:

```cmake
add_executable(myapp main.c)

avr_register_strip_target(myapp)
avr_register_print_size_target(myapp)
```

`avr_register_strip_target()` modifies the post-build binary. `avr_register_print_size_target()` reports the memory usage using the AVR toolchain's `avr-size` program.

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
- **`find_package` cannot find `AvrToolchain`:** Set `CMAKE_PREFIX_PATH` to the installed `AvrToolchain/cmake` directory, such as `-DCMAKE_PREFIX_PATH=/usr/local/lib/AvrToolchain/cmake`.
- **Pointer-size check fails:** This toolchain requires an AVR compiler that reports 2-byte pointers. Check that `AVR_TOOLCHAIN_PREFIX` points to the intended AVR GCC installation and that its compiler can compile and link test programs.
- **`SERIAL_PORT not specified`:** Pass the host serial device to CMake, for example `-DSERIAL_PORT=/dev/ttyACM0`, `-DSERIAL_PORT=/dev/cu.usbmodem1101`, or `-DSERIAL_PORT=COM3`.
- **Upload says HEX conversion must be registered:** Call `avr_hexify_target(target)` before `avr_register_upload_target(target)`.
- **Avrdude cannot open the serial port:** Check that the device name is correct, the board is connected, no other process is using the port, and that the current user has permission to access it.

## Files

- `AvrToolchainConfig.cmake`: CMake package entry point and board-selection helpers.
- `ArduinoUnoConfig.cmake`: Configuration for the Arduino Uno board.
- `attiny84Config.cmake`: Configuration for the ATtiny84 board.
- `avr-toolchain.cmake.in`: Template for the toolchain file.

## License

This project is licensed under the MIT License. See the LICENSE file for details.
