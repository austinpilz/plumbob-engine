import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
from PIL import Image

root = Path.cwd()
sys.path.insert(0, str(root / 'tools/blender_objects'))
from studio_max import SpriteBaker

designs = {
    'pendant': ('HighSociety','high-society','LampsFloorAnimated2.iff','0x8f667b23','0xec5a23f7',975,
             '"High Society" Disco Ball',
             'The first thing to go up at the Velvet Palm. The last thing to stop spinning.',
             {100+i:'pendant'+str(i) for i in range(6)}),
    'cabinet': ('TopShelf','top-shelf','Lamps2.iff','0x94f5cda8','0xec5a23f8',475,
             '"Top Shelf" Bottle Display',
             'A fine selection of vintage glass. The contents were sampled at the factory.',
             {200:'cabinet0',201:'cabinet1'}),
    'stemware': ('BottomsUp','bottoms-up','Lamps2.iff','0x94f5cda8','0xec5a23fb',425,
             'Bottoms Up Glass Rack',
             'Hanging the glasses upside down keeps the dust out. It also makes it fairly easy to spot the one that was put away full.',
             {200:'stemware0',201:'stemware1'}),
    'service': ('DoubleShift','double-shift','Lamps2.iff','0x94f5cda8','0xec5a23fc',495,
             'Double Shift Bar Display',
             'Two shakers, one for each bartender. On a quiet night the second one is used for tips.',
             {200:'service0',201:'service1'}),
    'counter': ('NightCap','night-cap','Counters4.iff','0xe0f3926b','0xec5a23fd',525,
             'Nightcap Counter',
             'A brass lip catches the light. The recessed base spares the toes.',
             {200:'counter1'}),
    'bolt': ('LiveWire','live-wire','Lamps2.iff','0x94f5cda8','0xec5a23f9',365,
             '"Live Wire" Neon Sign',
             'Lightning strikes twice. Once when you plug it in and again when the bill arrives.',
             {200:'bolt0',201:'bolt1'}),
    'martini': ('DryLight','dry-light','Lamps2.iff','0x94f5cda8','0xec5a23fa',395,
             '"Extra Dry" Neon Sign',
             'One hundred and ten volts. One olive.',
             {200:'martini0',201:'martini1'}),
    'stack': ('SoundBarrier','sound-barrier','LampsFloorAnimated2.iff','0x8f667b23','0xec5a23f6',595,
             '"Sound Barrier" Light Show',
             'The neighbors were delighted when we took the speakers out. They called back about the lights.',
             {100+i:'stack'+str(i) for i in range(6)}),
    'strip': ('SunsetStrip','sunset-strip','Lamps2.iff','0x94f5cda8','0xec5a23f5',485,
             '"Sunset Strip" Neon Tower',
             'The sun went down on the original Sunset Strip in 1986. A quick change of transformers and it was back up by midnight.',
             {200:'stripoff',201:'striplit'}),
    'camera': ('BigFlash','big-flash','Sculptures2.iff','0xa805e814','0xec5a23f4',695,
             '"Big Flash" Automatic Camera',
             'The inventor set the timer for three seconds. His chair was four seconds away. The family has some lovely pictures of his back.',
             {700+i:'camera'+str(i) for i in range(3)}),
    'palm': ('LastResort','last-resort','Lamps2.iff','0x94f5cda8','0xec5a23f1',235,
             '"Last Resort" Floor Lamp',
             'The first of these lamps stood outside the Velvet Palm until a homesick tourist tried to climb it. Our new model has a weighted brass base. The coconuts are still glass.',
             {200:'palmoff',201:'palmlit'}),
    'cage': ('GildedCage','gilded-cage','DanceCage.iff','0x9cb1bb9b','0xec5a23f2',1950,
             'The Gilded Cage',
             'After a brief engagement at the municipal zoo, the Gilded Cage has been fitted with a sprung dance floor and footlights. Buy two and settle the question of who can dance.',
             {100+i:'cage'+str(i) for i in range(6)}),
    'ball': ('LookingGlass','looking-glass','LampsFloorAnimated2.iff','0x8f667b23','0xec5a23f3',825,
             '"Looking Glass" Mirror Ball',
             'Four hundred and forty-eight tiny mirrors, two spotlights and one quiet motor. The manufacturer regrets that it cannot be held responsible for anything done under the influence of this lamp.',
             {100+i:'ball'+str(i) for i in range(6)})
}

def bake(model):
    filename, key, template, parent, guid, price, name, description, states = designs[model]
    out = root / 'runtime/nightlife' / model
    baker = SpriteBaker(out)
    views = baker.family(states)
    if model == 'counter':
        views.update({201:views[200],202:views[200]})
    base, *rest = views
    profile = baker.preview[states[rest[0] if len(states)>1 else base], 1 if model in ('cage','camera') else 16].copy()
    profile.thumbnail((40,40), Image.Resampling.LANCZOS)
    icon = Image.new('RGBA',(40,40))
    icon.paste(profile,((40-profile.width)//2,(40-profile.height)//2))
    icon.save(out / f'{model}.png')
    fixture = dict(file=key, template=template, templateObject=parent, linkTemplate=True,
                   guid=guid, price=price, catalogName=name, description=description,
                   catalogIcon=f'{model}.png',graphics=dict(groups=[base], views=views[base],
                   variants=[dict(group=i,views=views[i]) for i in rest]))
    if model == 'camera':
        fixture['fields'] = {'NumGraphics':len(states)}
    spec = out / f'{model}.json'
    spec.write_text(json.dumps(dict(packID='local.nightlife', objects=[fixture])))
    cli = root / 'native/SimsSimulation/bin/Release/net9.0/SimsSimulation.dll'
    with tempfile.TemporaryDirectory(dir=out) as folder:
        dest = Path(folder) / 'pack'
        subprocess.run(['dotnet',str(cli),'--compile-object',str(spec),str(root/'runtime/game'),str(dest)],check=True)
        file, = dest.glob('files/Downloads/**/*.iff')
        shutil.copyfile(file, root / f'native/SimsEngine/Content/Nightlife/{filename}.iff')

for model in sys.argv[1:] or designs:
    bake(model)
