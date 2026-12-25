# Assemble la distribution autonome, compatible avec powah-update 1.x.
from pathlib import Path
import json,zlib
p=Path(__file__).resolve().parent
parts=["-- PowahDashboard | Noystequee | Version 2.0.0\n-- Distribution autonome generee depuis src/ et vendor/.\n"]
for name,path in [('Pixelbox','vendor/pixelbox_lite.lua'),('Graphics','src/graphics.lua'),('Dashboard','src/dashboard.lua')]:
    parts += [f'local {name}=(function()\n',(p/path).read_text(), '\nend)()\n']
parts += [(p/'src/core.lua').read_text()]
(p/'powah.lua').write_text(''.join(parts))
m={'version':'2.0.0','files':{}}
for name in ['powah.lua','install.lua']:
    data=(p/name).read_bytes()
    m['files'][name]={'size':len(data),'adler32':zlib.adler32(data)}
(p/'manifest.json').write_text(json.dumps(m,indent=2)+'\n')
