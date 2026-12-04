#!/usr/bin/env python3
"""make_whdload.py <version> - WHDLoad install + hard drive zip of Santa Stronkie.

build/whdload/SantaStronkie/            SantaStronkie.slave, SantaStronkie.info (tool WHDLoad),
                                        data/Santa (the game, unpacked), ReadMe.txt
build/SantaStronkie_V<ver>_WHDLoad.lha  (+ .zip)
build/SantaStronkie_V<ver>_harddrive.zip  drawer with Santa, Santa.info, ReadMe
build/drawer.info                       drawer icon (also used by the disk installer)"""
import os, sys, time, shutil, zipfile
TK = os.environ.get('AMIGA_TK', '/home/claude/amiga-toolkit')
sys.path.insert(0, os.path.join(TK, 'tools'))
from make_disk import icon_image, drawer_image
from make_whdload import diskobject, lha_entry, write_lha, read_lha
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
B = os.path.join(ROOT, 'build')
VER = sys.argv[1] if len(sys.argv) > 1 else '0.9'
DR = 'SantaStronkie'
readme = open(os.path.join(ROOT, 'ReadMe.txt'), encoding='latin-1').read().replace('\r\n', '\n').encode('latin-1')
drawer_info = diskobject(2, drawer_image())
open(os.path.join(B, 'drawer.info'), 'wb').write(drawer_info)

# --- WHDLoad
out = os.path.join(B, 'whdload'); shutil.rmtree(out, ignore_errors=True)
d = os.path.join(out, DR); os.makedirs(os.path.join(d, 'data'))
files = {
    DR + '.slave': open(os.path.join(B, DR + '.slave'), 'rb').read(),
    DR + '.info': diskobject(4, icon_image(), tool='WHDLoad', tooltypes=('SLAVE=' + DR + '.slave', 'PRELOAD')),
    'data/Santa': open(os.path.join(B, 'Santa'), 'rb').read(),
    'ReadMe.txt': readme,
}
for n, b in files.items():
    open(os.path.join(d, n), 'wb').write(b)
open(os.path.join(out, DR + '.info'), 'wb').write(drawer_info)
now = time.time()
ents = [lha_entry(DR + '/', b'', now, is_dir=True), lha_entry(DR + '/data/', b'', now, is_dir=True)]
for n, b in files.items():
    ents.append(lha_entry(DR + '/' + n, b, now))
ents.append(lha_entry(DR + '.info', drawer_info, now))
arc = os.path.join(B, '%s_V%s_WHDLoad.lha' % (DR, VER))
write_lha(arc, ents)
back = dict(read_lha(arc))
for n, b in files.items():
    assert back[DR + '/' + n] == b, n
with zipfile.ZipFile(os.path.join(B, '%s_V%s_WHDLoad.zip' % (DR, VER)), 'w', zipfile.ZIP_DEFLATED) as z:
    for n, b in files.items():
        z.writestr(DR + '/' + n, b)
    z.writestr(DR + '.info', drawer_info)
# --- hard drive / CF card zip (plain program, no intro)
with zipfile.ZipFile(os.path.join(B, '%s_V%s_harddrive.zip' % (DR, VER)), 'w', zipfile.ZIP_DEFLATED) as z:
    z.writestr(DR + '/Santa', open(os.path.join(B, 'Santa'), 'rb').read())
    z.writestr(DR + '/Santa.info', open(os.path.join(B, 'Santa.info'), 'rb').read())
    z.writestr(DR + '/ReadMe', readme)
    z.writestr(DR + '.info', drawer_info)
print('WHDLoad + hard drive zip V%s done' % VER)
