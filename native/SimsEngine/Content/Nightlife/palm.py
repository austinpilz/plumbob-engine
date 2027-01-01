from pathlib import Path
from math import sin, cos, pi, tau
import sys
import bpy
import numpy as np

repo = Path.cwd()
sys.path.insert(0, str(repo / 'tools/blender_objects'))
from studio_max import Studio
sys.path.insert(0, str(Path(__file__).parent))
from night_glass import tubing, bounce, tube_profile

strip = '--strip' in sys.argv
out = repo / 'runtime/nightlife' / ('strip' if strip else 'palm')
studio = Studio(out, 2.79 if strip else 2.02)
lathe, ring, post, oval, sweep = (studio.rig[a] for a in ('lathe', 'ring', 'post', 'oval', 'sweep'))
brass, ink, plum, coral, leaf, trunk, milk = 'b28234', '241d2a', '5c1741', 'e72a57', '1bbeac', 'ef8e2d', 'edd8ab'
neon = {coral: (1.34, .071, .31), leaf: (.032, 1.02, .75), trunk: (1.3, .56, .084), milk: (1., .86, .51)}
def code(material):
    return material.name.split()[-1].split('.')[0]

def finish(material):
    key = code(material)
    if key == '9cb1d2': return studio.finish(material, 76, .86, .008)
    if key == brass: return studio.finish(material, 62, .83, .016)
    if key in (ink, plum): return studio.finish(material, 42, .24, .011)
    f = studio.finish(material, 38, .36, .006)
    if lit and key in neon: f[18:22] = [*neon[key], .73]
    return f

def pigment(x, normal, view, local, ids, props):
    color, fine = studio.env['pigment'](x, normal, view, local, ids, props)
    reflection = 2 * (normal @ view)[:,None] * normal - view
    longitude = np.arctan2(reflection[:,0], reflection[:,1])
    room = np.interp(reflection[:,2], [-1,-.38,-.16,-.05,.08,.2,.29,.43,.65,1],
                     [.34,.87,.19,.32,1.87,1.18,.74,2.1,1.3,.99])
    panes = np.maximum(0, np.cos(longitude*5.2))**8
    emitters = np.zeros(len(x), bool)
    for i, material in enumerate(studio.env['materials']):
        mask = ids == i
        key = code(material)
        if key in (brass, '9cb1d2'):
            color[mask] *= (.4*room[mask]**2 + 2.4*panes[mask])[:,None]
        elif key in (ink, plum):
            color[mask] *= (.67 + .3*room[mask] + .62*panes[mask])[:,None]
        elif key in neon:
            facing = normal[mask] @ view
            if strip and key in (leaf,coral,'48b9ff','833eee'):
                facing = tube_profile(x[mask], facing)
            tubing(props, mask, facing, neon[key], lit)
            if lit: emitters |= mask
            else: color[mask] *= .42
    bounce(x, props, emitters)
    return color, fine

def fair(obj, n=2):
    mod = obj.modifiers.new('Polish', 'SUBSURF')
    mod.levels = mod.render_levels = n
    return obj

def turn(name, profile, mat):
    return fair(lathe(name, 0, 0, profile, mat), 2)

def band(name, z, radius, width, mat):
    return fair(ring(name, (0,0,z), radius, width, mat), 3)

def tube(name, points, r, mat, closed=False):
    return fair(sweep(name, points, r, mat, closed), 3)

def build():
    turn('Cast shoe', [(0,.269),(.004,.278),(.016,.286),(.039,.286),(.044,.28),(.049,.262),(.056,.241)], ink)
    band('Lower bumper', .048, .26, .014, brass)
    turn('Plinth', [(.05,.242),(.06,.249),(.085,.249),(.094,.243),(.11,.21),(.123,.202),(.129,.197)], brass)
    turn('Bell', [(.122,.196),(.14,.196),(.161,.19),(.201,.159),(.294,.119),(.323,.12),(.335,.118)], ink)
    for z, r in [(.143,.19), (.297,.122),(.342,.13),(.834,.13),(.88,.143)]:
        band('Beaded brass trim',z,r,.013,brass)
    band('Signal band', .32, .123, .015, coral)
    turn('Reeded shaft', [(.34,.122),(.35,.122),(.36,.106),(.8,.106),(.832,.119),(.841,.12)], plum)
    for k in range(10):
        a = k*tau/10
        x,y = .106*cos(a), .106*sin(a)
        fair(post('Brass reed', (x,y,.59), .014, .47, brass),1)
    band('Marker', .855,.128,.018,coral)
    turn('Crown', [(.87,.133),(.886,.147),(.933,.188),(.958,.2),(.972,.2),(.982,.189),(.992,.156)],ink)
    band('Cornice',.961,.194,.015,brass)
    turn('Turned mount',[(.98,.164),(1.007,.164),(1.02,.15),(1.045,.13),(1.057,.115),(1.101,.103)],brass)
    for radius, y, section, color in [(.451,0,.044,plum),(.48,0,.016,brass),(.452,-.044,.02,coral),(.452,.044,.02,coral)]:
        fair(ring('Sunset halo',(0,y,1.51),radius,section,color,(pi/2,0,0)),3)
    tube('Palm standard', [(-.036,0,1.057),(-.097,0,1.22),(-.072,0,1.385),(.026,0,1.59)],.049,brass)
    for side in (-1,1):
        tube('Trunk neon', [(-.036,side*.048,1.057),(-.097,side*.048,1.22),(-.072,side*.048,1.385),(.026,side*.048,1.59)],.019,trunk)
    for j,(end, rise, height) in enumerate([(-.365,.098,-.102),(-.279,.207,.142),(-.083,.212,.274),(.222,.189,.19),(.373,.092,-.088),(.235,-.036,-.236),(-.218,-.044,-.19)]):
        center = .026, .0, 1.59
        middle = end*.55, .013*(j%3-1), 1.59+rise
        tip = end, .002, 1.59+height
        underside = end*.47,.0,1.59+rise-.101
        tube('Rolled frond', [center,middle,tip,underside],.026,leaf,True)
    for x,z,r in [(-.035,1.548,.05),(.083,1.547,.052),(.024,1.462,.045)]:
        for side in [-1,1]:
            fair(oval('Amber drupe',(x,.072*side,z),(2*r,2*r,2*r),milk),2)

def sunset():
    box = studio.rig['box']
    chrome, violet, ice = '9cb1d2', '833eee', '48b9ff'
    colors = ['fa2586','fc3172','ff4d59','ff7440','ff972d','ffbd3a','ffd858']
    neon.update({violet:(.52,.07,1.3), ice:(.11,.82,1.4)})
    for k,c in enumerate(colors):
        neon[c] = (1.43,.04 + .14*k,.42 - .054*k)
    def block(name, x, y, z, w, d, h, color, bevel=.009):
        fair(box(name, (x,y,z), (w,d,h), color, bevel), 2)
    for z, w, h, c in [(.048,.94,.096,ink),(.112,.91,.032,chrome),(.155,.86,.055,plum),(.196,.85,.025,coral),(.235,.8,.05,ink)]:
        block('Stepped plinth',0,0,z,w,w*.72,h,c)
    block('Black lacquer',0,0,1.091,.64,.41,1.68,ink,.035)
    for side in (-1,1):
        for j in range(3):
            x=side*(.326+.061*j)
            h=2.26-j*.175
            block('Staggered fin',x,0,.24+h/2,.063,.49-j*.038,h,chrome if j==0 else plum)
            for face in (-1,1):
                for z in (.305,h+.195):
                    fair(post('Electrode',(x,face*(.248-.019*j),z),.032,.067,chrome),1)
                tube('Argon',[(x,face*(.248-.019*j),.28),(x,face*(.248-.019*j),h+.22)],.023,[ice,leaf,violet][j])
        for x in (-.26, .26):
            for z in (.327,1.42):
                fair(oval('Chromed stud',(x,side*.206,z),(.054,.039,.054),chrome),2)
        for j in range(5):
            z=.43+j*.216
            tube('Chevron', [(-.30,side*.226,z+.134),(0,side*.226,z),(.30,side*.226,z+.134)],.031, [violet,coral,coral,leaf,ice][j])
        for j in range(5):
            block('Louvre',0,side*.219,1.52+j*.049,.59,.056,.029,chrome)
    for y,r,t,c in [(0,.453,.062,ink),(.052,.464,.018,chrome),(-.052,.464,.018,chrome),(.078,.445,.023,coral),(-.078,.445,.023,coral)]:
        fair(ring('Corona',(0,y,2.24),r,t,c,(pi/2,0,0)),3)
    for j in range(14):
        dz=(j-6.5)*.056
        w=2*(.401**2-dz**2)**.5
        block('Setting sun',0,0,2.24+dz,w,.105,.023+.0024*j,colors[j//2])
    for face in (-1,1):
        def arc(points, rad, c):
            tube('Thunderbolt', [(x,face*.123,z) for x,z in points],rad,c)
        bolt = [(.105,2.538),(-.116,2.222),(.097,2.272),(-.122,1.908)]
        arc(bolt,.062,ink)
        tube('Xenon', [(x,face*.182,z) for x,z in bolt],.028,leaf)
        for x,z in (bolt[0],bolt[-1]):
            fair(post('Terminal',(x,face*.121,z),.038,.144,chrome,angle=(pi/2,0,0)),2)

for lit in [True, False]:
    if strip: sunset()
    else: build()
    bpy.context.view_layer.update()
    total = sum(len(o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data.loop_triangles)
                for o in studio.scene.objects if o not in studio.initial and o.type == 'MESH')
    print('Palm meshes', total, flush=True)
    label = ('strip' if strip else 'palm') + ('lit' if lit else 'off')
    if lit and '--save' in sys.argv:
        bpy.ops.wm.save_as_mainfile(filepath=str(out/('Sunset Strip.blend' if strip else 'The Last Resort.blend')),compress=True)
    studio.render(label, finish, pigment)
    if '--study' in sys.argv: break
