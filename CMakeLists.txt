cmake_minimum_required(VERSION 3.21)
project(nmon VERSION 16 LANGUAGES C)

set(NMON_VERSION "16t" CACHE STRING "nmon source version (nmon<VERSION>.c)")
option(NMON_MAINFRAME "Build with -D MAINFRAME (make mainframe)" OFF)
option(NMON_GPU "Build with -D NVIDIA_GPU, linking libnvidia-ml (make gpu)" OFF)
set(NMON_NVML_LIBRARY "/usr/lib64/libnvidia-ml.so" CACHE FILEPATH "NVML library for NMON_GPU")
option(NMON_MIN_SIZE "Optimize for smallest binary: -Os, gc-sections, strip, minimal ncurses" OFF)
set(NMON_RUNTIME_ID "" CACHE STRING "Target label used in binary name when cross-compiling, e.g. linux-arm64")

if(NOT CMAKE_SYSTEM_NAME STREQUAL "Linux")
    message(FATAL_ERROR "nmon is Linux only.")
endif()

# ---- HW: same mapping as the Makefile (ppc64le -> POWER, x86_64 -> X86) ----
string(TOLOWER "${CMAKE_SYSTEM_PROCESSOR}" _arch)
if(_arch MATCHES "^ppc64le$|^powerpc64le$")
    set(NMON_HW POWER)
elseif(_arch MATCHES "^(x86_64|amd64|i[3-6]86)$")
    set(NMON_HW X86)
elseif(_arch MATCHES "^(aarch64|arm64|arm.*)$")
    set(NMON_HW ARM)
elseif(_arch MATCHES "^s390x$")
    set(NMON_HW MAINFRAME_HW)
else()
    message(FATAL_ERROR "Unsupported processor: ${CMAKE_SYSTEM_PROCESSOR}")
endif()

# ---- OSNAME/OSVERSION from /etc/os-release (native builds only) ----
set(NMON_OS "")
if(NOT CMAKE_CROSSCOMPILING AND EXISTS /etc/os-release)
    file(STRINGS /etc/os-release _osrel)
    foreach(_l IN LISTS _osrel)
        if(_l MATCHES "^NAME=(.*)$")
            set(_name "${CMAKE_MATCH_1}")
        elseif(_l MATCHES "^VERSION_ID=(.*)$")
            set(_ver "${CMAKE_MATCH_1}")
        endif()
    endforeach()
    string(REPLACE "\"" "" _name "${_name}")
    string(REPLACE "\"" "" _ver "${_ver}")
    string(REGEX REPLACE "Red Hat Enterprise Linux( Server| Workstation)?" "RHEL" _name "${_name}")
    string(REPLACE "CentOS Linux" "CentOS" _name "${_name}")
    string(REPLACE "Fedora Linux" "Fedora" _name "${_name}")
    string(REPLACE "Debian GNU/Linux" "Debian" _name "${_name}")
    string(REPLACE "Oracle Linux Server" "OracleLinux" _name "${_name}")
    string(REPLACE " " "" _name "${_name}")
    string(REGEX REPLACE "\\..*$" "" _ver "${_ver}")
    set(NMON_OS "${_name}${_ver}")
elseif(NMON_RUNTIME_ID)
    set(NMON_OS "${NMON_RUNTIME_ID}")
endif()

set(NMON_BINARY "nmon_${NMON_HW}")
if(NMON_OS)
    string(APPEND NMON_BINARY "_${NMON_OS}")
endif()
string(APPEND NMON_BINARY "_${NMON_VERSION}")
if(NMON_GPU)
    string(APPEND NMON_BINARY "_gpu")
endif()

set(NMON_SOURCE "${CMAKE_CURRENT_SOURCE_DIR}/nmon${NMON_VERSION}.c")
if(NOT EXISTS "${NMON_SOURCE}")
    message(FATAL_ERROR "Missing ${NMON_SOURCE}")
endif()

# ---- ncurses ----
# Native: system ncurses. Cross (zig cc): zig ships no ncurses, so build it
# from source for the target unless NCURSES_ROOT points at a prebuilt one.
set(NMON_NCURSES_VERSION "6.5" CACHE STRING "ncurses version built for cross targets")
set(NMON_NCURSES_URL "https://ftp.gnu.org/gnu/ncurses/ncurses-${NMON_NCURSES_VERSION}.tar.gz" CACHE STRING "ncurses tarball URL")
set(NCURSES_ROOT "" CACHE PATH "Prebuilt target ncurses prefix (include/, lib/); skips the bundled build")

add_executable(nmon "${NMON_SOURCE}")
set_target_properties(nmon PROPERTIES OUTPUT_NAME "${NMON_BINARY}")
if(NMON_MIN_SIZE)
    set(_size_flags -Os -ffunction-sections -fdata-sections)
    target_compile_options(nmon PRIVATE ${_size_flags} -Wall)
    target_link_options(nmon PRIVATE -Wl,--gc-sections -s)
else()
    target_compile_options(nmon PRIVATE -g -O2 -Wall)
endif()
target_compile_definitions(nmon PRIVATE ${NMON_HW})
if(NMON_OS AND NOT CMAKE_CROSSCOMPILING)
    target_compile_definitions(nmon PRIVATE ${NMON_OS})
endif()
if(NMON_MAINFRAME)
    target_compile_definitions(nmon PRIVATE MAINFRAME)
endif()
if(NMON_GPU)
    target_compile_definitions(nmon PRIVATE NVIDIA_GPU)
    target_link_libraries(nmon PRIVATE "${NMON_NVML_LIBRARY}")
endif()
target_link_libraries(nmon PRIVATE m)

if(NOT CMAKE_CROSSCOMPILING)
    find_package(Curses REQUIRED)
    target_include_directories(nmon PRIVATE ${CURSES_INCLUDE_DIRS})
    target_link_libraries(nmon PRIVATE ${CURSES_LIBRARIES})
else()
    if(NOT NCURSES_ROOT)
        include(ExternalProject)
        # autoconf host triple: strip glibc version suffix from the zig target
        string(REGEX REPLACE "\\.[0-9.]+$" "" _host "${ZIG_TARGET}")
        # Explicit, textually different --build forces autoconf into cross mode
        # even when the target arch equals the host arch (e.g. musl-x64).
        set(_build "${CMAKE_HOST_SYSTEM_PROCESSOR}-pc-linux-gnu")
        set(_prefix "${CMAKE_BINARY_DIR}/ncurses-install")
        set(_zig "${ZIG_EXECUTABLE}")
        if(NMON_MIN_SIZE)
            set(_nc_cflags "CFLAGS=-Os -ffunction-sections -fdata-sections")
            set(_nc_fallbacks linux,vt100,xterm)
            set(_nc_extra --disable-leaks --without-trace --disable-echo)
        else()
            set(_nc_cflags "CFLAGS=-O2")
            set(_nc_fallbacks linux,vt100,xterm,xterm-256color,screen,tmux)
            set(_nc_extra "")
        endif()
        # zig cc cannot be used as a single CC word in some autoconf checks, so
        # use tiny wrapper scripts.
        set(_wrap "${CMAKE_BINARY_DIR}/zigwrap")
        file(MAKE_DIRECTORY "${_wrap}")
        foreach(_t cc:cc ar:ar ranlib:ranlib)
            string(REPLACE ":" ";" _p "${_t}")
            list(GET _p 0 _n)
            list(GET _p 1 _sub)
            if(_n STREQUAL "cc")
                file(WRITE "${_wrap}/zcc" "#!/bin/sh\nexec \"${_zig}\" cc -target ${ZIG_TARGET} \"$@\"\n")
                file(CHMOD "${_wrap}/zcc" PERMISSIONS OWNER_READ OWNER_WRITE OWNER_EXECUTE GROUP_READ GROUP_EXECUTE WORLD_READ WORLD_EXECUTE)
            else()
                file(WRITE "${_wrap}/z${_n}" "#!/bin/sh\nexec \"${_zig}\" ${_sub} \"$@\"\n")
                file(CHMOD "${_wrap}/z${_n}" PERMISSIONS OWNER_READ OWNER_WRITE OWNER_EXECUTE GROUP_READ GROUP_EXECUTE WORLD_READ WORLD_EXECUTE)
            endif()
        endforeach()
        ExternalProject_Add(ncurses_ext
            URL "${NMON_NCURSES_URL}"
            DOWNLOAD_EXTRACT_TIMESTAMP TRUE
            CONFIGURE_COMMAND ${CMAKE_COMMAND} -E env
                "CC=${_wrap}/zcc" "AR=${_wrap}/zar" "RANLIB=${_wrap}/zranlib" "BUILD_CC=cc" "${_nc_cflags}"
                <SOURCE_DIR>/configure --build=${_build} --host=${_host} --with-build-cc=cc "--with-build-cflags=-O2" --prefix=${_prefix}
                --without-shared --without-debug --without-progs --without-tests
                --without-cxx --without-cxx-binding --without-ada --without-manpages
                --disable-database --with-fallbacks=${_nc_fallbacks} ${_nc_extra}
                --with-terminfo-dirs=/etc/terminfo:/lib/terminfo:/usr/share/terminfo
                --enable-overwrite --disable-stripping --without-gpm --enable-widec=no
            BUILD_COMMAND ${CMAKE_COMMAND} -E env "BUILD_CC=cc" make -j8
            INSTALL_COMMAND make install.libs install.includes
            BUILD_BYPRODUCTS "${_prefix}/lib/libncurses.a")
        add_dependencies(nmon ncurses_ext)
        set(NCURSES_ROOT "${_prefix}")
        file(MAKE_DIRECTORY "${_prefix}/include")
    endif()
    target_include_directories(nmon PRIVATE "${NCURSES_ROOT}/include")
    target_link_libraries(nmon PRIVATE "${NCURSES_ROOT}/lib/libncurses.a")
endif()

install(TARGETS nmon RUNTIME DESTINATION bin)
