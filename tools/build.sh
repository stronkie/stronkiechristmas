#!/bin/sh
# build.sh - Santa Stronkie - Elf Rescue: assemble, pack, ADF (+ boot intro), demo,
# hard drive zip, WHDLoad. Needs: . $AMIGA_TK/setup.sh (vasm + packer)
#   tools/build.sh          full build (assets, music, game, demo, disks)
#   QUICK=1 tools/build.sh  game ADF only, no intro (for testing)
set -e
cd "$(dirname "$0")/.."
TK=${AMIGA_TK:-/home/claude/amiga-toolkit}
export PATH="$PATH:$TK/bin"
NAME=SantaStronkie
VER=${VER:-0.95}
VOL="Santa Stronkie"
mkdir -p build
[ -n "$NOASSETS" ] || { python3 tools/make_assets.py; python3 tools/make_music.py; }
cd src
vasmm68k_mot -quiet -m68000 -Fhunkexe -kick1hunks -nosym -o ../build/Santa main.s
vasmm68k_mot -quiet -m68000 -Fhunkexe -kick1hunks -nosym -DDEMO=1 -o ../build/SantaDemo main.s
vasmm68k_mot -quiet -m68000 -Fhunkexe -kick1hunks -nosym -o ../build/Loader loader.s
cd ..
python3 $TK/tools/make_icon.py build/Santa.info >/dev/null 2>&1; rm -f build/*.info.png
python3 tools/make_whdload.py $VER >/dev/null 2>&1 || true   # makes build/drawer.info first time
(cd src && vasmm68k_mot -quiet -m68000 -Fhunkexe -kick1hunks -nosym -o ../build/Install install.s \
        && vasmm68k_mot -quiet -m68000 -Fhunkexe -nosym -o ../build/SantaStronkie.slave whdload.s)
python3 tools/make_whdload.py $VER
mkdisk() { # $1 program, $2 adf, $3 volume
  rm -rf build/disk && mkdir -p build/disk/s
  python3 $TK/tools/pack/crunch.py build/$1 build/disk/Santa >/dev/null
  python3 $TK/tools/pack/crunch.py build/Loader build/disk/Loader >/dev/null
  cp build/Santa.info build/disk/Santa.info
  cp build/Install build/disk/Install
  python3 $TK/tools/make_icon.py build/disk/Install.info >/dev/null 2>&1 || true
  cp ReadMe.txt build/disk/ReadMe 2>/dev/null || true
  rm -f build/disk/*.png
  printf 'Loader\n' > build/disk/s/startup-sequence
  python3 $TK/tools/adf.py build build/$2 "$3" build/disk $TK/tools/bootblock.bin >/dev/null
}
mkdisk Santa ${NAME}_V${VER}_nointro.adf "$VOL"
[ -n "$QUICK" ] && { echo "built build/${NAME}_V${VER}_nointro.adf"; exit 0; }
mkdisk SantaDemo ${NAME}_Demo_nointro.adf "$VOL Demo"
( cd $TK/intro && [ -f disk/SSIntro ] || ./build.sh >/dev/null )
python3 $TK/tools/add_intro.py build/${NAME}_V${VER}_nointro.adf build/${NAME}_V${VER}.adf
python3 $TK/tools/add_intro.py build/${NAME}_Demo_nointro.adf build/${NAME}_Demo.adf
echo "built build/${NAME}_V${VER}.adf build/${NAME}_Demo.adf"
