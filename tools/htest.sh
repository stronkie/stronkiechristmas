#!/bin/sh
# htest.sh script.txt [extra vasm opts] - assemble with symbols, run in the 68000 harness
# (1 MB chip, no slow RAM, raw interrupts), shots -> build/hshots/*.png
cd "$(dirname "$0")/.."
export PATH="$PATH:${AMIGA_TK:-/home/claude/amiga-toolkit}/bin"
S=$1; shift
(cd src && vasmm68k_mot -quiet -m68000 -Fhunkexe -kick1hunks "$@" -o ../build/test.game main.s) || exit 1
mkdir -p build/hshots
CHIP1M=1 HIOS=1 NOSLOW=1 timeout 300 tools/harness2/amiga build/test.game build "$S" build/hshots 2>&1 | grep -v "^   hunk\|^   memory"
python3 - <<'PY'
import glob, os
from PIL import Image
for f in glob.glob('build/hshots/*'):
    if f.endswith('.png'): continue
    try:
        Image.open(f).resize((640, 512), 0).save(f + '.png'); os.remove(f)
    except Exception: pass
PY
