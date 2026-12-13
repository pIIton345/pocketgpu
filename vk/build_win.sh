#!/bin/bash
# Build for Windows with zig cc (no Visual Studio required).
#   vk/build_win.sh [out_dir]       default is D:/iphone-rpc/vkbuild
#   vk/build_win.sh [out_dir] icd   driver only (choose one or more from icd, server, tools, tests)
# Built with -g and sidecar .pdb files so function names appear in crash logs
set -e
export PATH="/d/tools/zig-x86_64-windows-0.17.0:$PATH"
cd "$(dirname "$0")"
OUT=${1:-/d/iphone-rpc/vkbuild}
shift || true
WHAT=${*:-icd server tools tests}
VKH=-I/d/iphone-rpc/third_party/Vulkan-Headers/include
VKLIB=/c/Windows/System32/vulkan-1.dll
CC="zig cc -target x86_64-windows-gnu -O2 -g"
mkdir -p "$OUT" "$OUT/d3d11"
for w in $WHAT; do
    case $w in
    icd)
        # winmm is used for present pacing (timeBeginPeriod)
        $CC -Wall -Wextra -Wno-unused-parameter -shared $VKH icd/icd.c -o "$OUT/iphone_icd.dll" \
            -lws2_32 -lgdi32 -luser32 -ldbghelp -lole32 -loleaut32 -lwindowscodecs -luuid -lwinmm
        echo "Driver: $OUT/iphone_icd.dll"
        ;;
    icd32)
        # For 32-bit apps (e.g. Unigine Heaven), placed in $OUT/x86. Passes icd32.def to export names without stdcall @N suffix
        mkdir -p "$OUT/x86"
        zig cc -target x86-windows-gnu -O2 -g -Wall -Wextra -Wno-unused-parameter -shared $VKH icd/icd.c icd/icd32.def -o "$OUT/x86/iphone_icd.dll" \
            -lws2_32 -lgdi32 -luser32 -ldbghelp -lole32 -loleaut32 -lwindowscodecs -luuid -lwinmm
        cp -f "$OUT/iphone_icd.json" "$OUT/x86/" # Same contents (points to iphone_icd.dll beside it)
        echo "32-bit driver: $OUT/x86/iphone_icd.dll"
        ;;
    server)
        $CC -Wall -Wextra -Wno-unused-parameter $VKH -DVR_SERVER_MAIN -DVR_BW_IN_SERVER remote/server.c -o "$OUT/vk_server_new.exe" \
            -lws2_32 -lole32 -loleaut32 -lwindowscodecs -luuid -ldbghelp
        echo "PC mock receiver: $OUT/vk_server_new.exe (named separately from a running vk_server.exe)"
        ;;
    tools)
        $CC -Wall tools/stackdump.c -o "$OUT/stackdump.exe" -ldbghelp
        $CC -Wall $VKH tools/vklist.c -o "$OUT/vklist.exe" $VKLIB
        # Launcher that opens windows directly on a secondary monitor without flashing on the primary monitor (used by iphone-vk.cmd when IPHONE_VK_MONITOR is set)
        $CC -Wall -municode ../win/subwin.c -o "$OUT/subwin.exe" -luser32
        $CC -Wall -shared ../win/subwin_hook.c -o "$OUT/subwin_hook.dll" -luser32
        rm -f "$OUT/subwin_hook.lib"
        # For 32-bit apps (64-bit subwin.exe delegates to x86)
        mkdir -p "$OUT/x86"
        zig cc -target x86-windows-gnu -O2 -Wall -municode ../win/subwin.c -o "$OUT/x86/subwin.exe" -luser32
        zig cc -target x86-windows-gnu -O2 -Wall -shared ../win/subwin_hook.c -o "$OUT/x86/subwin_hook.dll" -luser32
        rm -f "$OUT/x86/subwin_hook.lib" "$OUT/x86/subwin.pdb" "$OUT/x86/subwin_hook.pdb"
        echo "Tools: stackdump, vklist, subwin (including x86)"
        ;;
    tests)
        for t in tri tri13 vecadd pushdesc copydesc copyimg extlist nullrec; do $CC $VKH tests/$t.c -o "$OUT/$t.exe" $VKLIB; done
        # Test mimicking GZDoom's Vulkan usage (per-frame descriptor sets, dynamic-offset UBO, multi-MB ring, hundreds of draws/images, push constants; tests/gzlike.c)
        $CC -Wall -Wextra -Wno-unused-parameter $VKH tests/gzlike.c -o "$OUT/gzlike.exe"
        # Crash diagnostic dump test (includes server.c; crash34)
        $CC -Wall -Wno-unused-parameter $VKH tests/rpdump.c -o "$OUT/rpdump.exe" -lws2_32 -lole32 -loleaut32 -lwindowscodecs -luuid -ldbghelp
        for t in d3d11tri d3d11cube d3d11event; do $CC -Wall -Wno-unused-parameter tests/$t.c -o "$OUT/d3d11/$t.exe" -ld3d11 -ldxguid -luuid -luser32 -lgdi32; done
        # Small DirectX 9/10 tests (tests/d3d9tri.c, d3d10tri.c). Place DXVK's d3d9.dll or d3d10core.dll/d3d11.dll/dxgi.dll beside them to run via the driver; 32-bit builds go in x86 (stand-in for 32-bit games like Need for Speed Carbon)
        mkdir -p "$OUT/dx910/x64" "$OUT/dx910/x86"
        $CC -Wall -Wno-unused-parameter tests/d3d9tri.c -o "$OUT/dx910/x64/d3d9tri.exe" -ld3d9 -luser32 -lgdi32
        $CC -Wall -Wno-unused-parameter tests/d3d10tri.c -o "$OUT/dx910/x64/d3d10tri.exe" -ld3d10 -ldxguid -luuid -luser32 -lgdi32
        zig cc -target x86-windows-gnu -O2 -g -Wall -Wno-unused-parameter tests/d3d9tri.c -o "$OUT/dx910/x86/d3d9tri.exe" -ld3d9 -luser32 -lgdi32
        zig cc -target x86-windows-gnu -O2 -g -Wall -Wno-unused-parameter tests/d3d10tri.c -o "$OUT/dx910/x86/d3d10tri.exe" -ld3d10 -ldxguid -luuid -luser32 -lgdi32
        # Geometry shader emulation test (scenes and comparison in tests/gs/gstest.c and cmp.py)
        $CC -Wall -Wno-unused-parameter tests/gs/gstest.c -o "$OUT/d3d11/gstest.exe" -ld3d11 -ldxguid -luuid -luser32 -lgdi32
        # 29 DirectX 11 feature test scenes (feat.exe list; comparison in tests/feat/cmp_all.py)
        $CC -Wall -Wno-unused-parameter tests/feat/feat.c -o "$OUT/d3d11/feat.exe" -ld3d11 -ldxguid -luuid -luser32 -lgdi32
        # Small DirectX 12 test (tests/d3d12/d3d12test.c). Place vkd3d-proton's d3d12.dll and d3d12core.dll beside it to run via the driver, otherwise runs native DirectX 12
        mkdir -p "$OUT/d3d12"
        $CC -Wall -Wextra -Wno-unused-parameter tests/d3d12/d3d12test.c -o "$OUT/d3d12/d3d12test.exe"
        echo "Tests: gzlike, tri, tri13, vecadd, pushdesc, copydesc, copyimg, extlist, d3d11/d3d11tri, d3d11/d3d11cube, d3d11/d3d11event, d3d11/gstest, d3d11/feat, d3d12/d3d12test"
        ;;
    *) echo "Unknown target: $w"; exit 2 ;;
    esac
done
