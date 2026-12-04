#!/usr/bin/env python3
"""emutest.py disk.adf outprefix "shot times" "events"
Boots the ADF in vAmigaWeb (A500, 68000, ECS Agnus 1 MB chip, no slow/fast RAM, AROS ROM).
events: "t:Key,Key" taps, "t:+Key" holds a key down, "t:-Key" releases it (t in seconds, may be float)
needs: python3 $AMIGA_TK/emu/serve.py $AMIGA_TK/emu/vamigaweb/emu &  (disk copied to games/)"""
import asyncio, json, sys
from playwright.async_api import async_playwright
adf, out = sys.argv[1], sys.argv[2]
shots = [float(x) for x in sys.argv[3].split(',')]
acts = sys.argv[4] if len(sys.argv) > 4 else ''
A = {}
for a in filter(None, acts.split(';')):
    t, k = a.split(':', 1); A.setdefault(float(t), []).extend(k.split(','))
cfg = {"url": f"http://127.0.0.1:8000/games/{adf}", "AROS": True, "port2": True, "navbar": False,
       "dialog_on_missing_roms": False, "dialog_on_disk": False}
url = "http://127.0.0.1:8000/index.html#" + json.dumps(cfg)
INIT = """var CHIPKB='""" + __import__('os').environ.get('CHIPKB','2048') + """';try{localStorage.setItem('OPT_AGNUS_REVISION','ECS_2MB');localStorage.setItem('OPT_CHIP_RAM',CHIPKB);
localStorage.setItem('OPT_SLOW_RAM','0');localStorage.setItem('OPT_FAST_RAM','0');localStorage.setItem('OPT_CPU_REVISION','0');}catch(e){}"""
async def main():
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome',
            args=['--autoplay-policy=no-user-gesture-required', '--use-gl=swiftshader', '--enable-unsafe-swiftshader'])
        pg = await b.new_page(viewport={'width': 1024, 'height': 800})
        await pg.add_init_script(INIT)
        msgs = []
        pg.on('console', lambda m: msgs.append(m.text))
        await pg.goto(url)
        ev = sorted(set(shots) | set(A)); t = 0
        clicked = False
        for s in ev:
            await pg.wait_for_timeout(int((s - t) * 1000)); t = s
            if s in A:
                if not clicked:
                    await pg.mouse.click(512, 400); clicked = True
                for k in A[s]:
                    if k.startswith('+'): await pg.keyboard.down(k[1:])
                    elif k.startswith('-'): await pg.keyboard.up(k[1:])
                    else:
                        await pg.keyboard.down(k); await pg.wait_for_timeout(120); await pg.keyboard.up(k); await pg.wait_for_timeout(150)
            if s in shots:
                await pg.screenshot(path=f"{out}_{int(s*10):04d}.png")
        await b.close()
asyncio.run(main())
