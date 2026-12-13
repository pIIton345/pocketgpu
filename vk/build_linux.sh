#!/bin/bash
# Build for Linux (including WSL and Steam Deck) with gcc. Window output uses X11 (xcb/Xlib) with JPEG frames (or H.264 with IPHONE_VK_VIDEO=1, decoded via FFmpeg libavcodec). No readback-defer version.
# X, libturbojpeg, and libavcodec are dlopen'd at runtime, so only gcc and Vulkan headers are required to build.
#   vk/build_linux.sh [out_dir]                 default is vk/build_linux
#   vk/build_linux.sh [out_dir] icd tests       choose from icd, icd32, tests, server, probe (icd32 is for 32-bit games and needs -m32 libc with gcc; server builds the Linux receiver, e.g. with lavapipe)
#                                               probe is the kit tool pgpu-probe (used by start-pocketgpu.sh and run-on-iphone-gpu.sh)
# To target an older glibc for release kits, override LINUX_CC (pc/make_linux_kit.py uses the same zig cc on Windows):
#   LINUX_CC="zig cc -target x86_64-linux-gnu.2.31 -mcpu=baseline" vk/build_linux.sh out_dir icd probe
# Vulkan headers: uses VK_HEADERS=dir if set, else third_party/Vulkan-Headers/include, else system headers
# Usage (after building):
#   VK_ICD_FILENAMES=out_dir/iphone_icd_linux.json IPHONE_VK=receiver_host:50061 out_dir/vecadd iPhone
#   VK_ICD_FILENAMES=out_dir/iphone_icd_linux.json IPHONE_VK=usb out_dir/wsitri iPhone 60      (USB iPhone, triangle in a window)
set -e
cd "$(dirname "$0")"
OUT=${1:-$PWD/build_linux}
shift || true
WHAT=${*:-icd tests}
if [ -n "$VK_HEADERS" ]; then VKH=-I$VK_HEADERS
elif [ -d ../../third_party/Vulkan-Headers/include ]; then VKH=-I$PWD/../../third_party/Vulkan-Headers/include
else VKH=; fi
CC="${LINUX_CC:-gcc} -O2 -g -Wall -Wextra -Wno-unused-parameter"
mkdir -p "$OUT"
for w in $WHAT; do
    case $w in
    icd)
        # -rdynamic: show caller symbol names on crash (IPHONE_VK_LOG=1)
        $CC -fPIC -shared -fvisibility=hidden -rdynamic $VKH icd/icd.c -o "$OUT/libiphone_icd.so" -lpthread -ldl
        cp -f icd/iphone_icd_linux.json "$OUT/" # library_path points to libiphone_icd.so beside it
        echo "Driver: $OUT/libiphone_icd.so (VK_ICD_FILENAMES=$OUT/iphone_icd_linux.json)"
        ;;
    icd32)
        # For 32-bit games (out_dir/i386). With zig: LINUX_CC="zig cc -target x86-linux-gnu.2.31 -mcpu=baseline"
        mkdir -p "$OUT/i386"
        if [ -n "$LINUX_CC" ]; then C32="$CC"; else C32="$CC -m32"; fi
        $C32 -fPIC -shared -fvisibility=hidden -rdynamic $VKH icd/icd.c -o "$OUT/i386/libiphone_icd.so" -lpthread -ldl
        echo "32-bit driver: $OUT/i386/libiphone_icd.so"
        ;;
    tests)
        # Tests reuse the Windows .c files; #include <windows.h> resolves to tests/linux_shim/windows.h (thin shim)
        for t in vecadd tri tri13 copyimg pushdesc copydesc extlist; do
            $CC $VKH -Itests/linux_shim tests/$t.c -o "$OUT/$t" -ldl -l:libvulkan.so.1
        done
        # X11 window test and write-watch benchmark; X and Vulkan loader are loaded via dlopen
        $CC $VKH -Itests tests/wsitri.c -o "$OUT/wsitri" -ldl
        $CC $VKH -Itests/linux_shim tests/wwbench.c -o "$OUT/wwbench" -ldl -l:libvulkan.so.1
        echo "Tests: $OUT/{vecadd,tri,tri13,copyimg,pushdesc,copydesc,extlist,wsitri,wwbench}"
        ;;
    probe)
        $CC $VKH tools/pgpu_probe.c -o "$OUT/pgpu-probe" -ldl
        echo "Kit tool: $OUT/pgpu-probe"
        ;;
    server)
        $CC -w $VKH -DVR_SERVER_MAIN remote/server.c -o "$OUT/vk_server_linux" -lpthread -ldl -lm -l:libvulkan.so.1
        echo "Linux receiver: $OUT/vk_server_linux 127.0.0.1 50330"
        ;;
    esac
done
