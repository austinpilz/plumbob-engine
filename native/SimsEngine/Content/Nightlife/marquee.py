from pathlib import Path
from math import sin, cos, pi, tau
import sys
import bpy
import numpy as np

repo = Path(__file__).resolve().parents[2] if Path(__file__).parent.name == 'nightlife' else Path.cwd()
sys.path.insert(0, str(repo / 'tools/blender_objects'))
from studio_max import Studio
sys.path.insert(0, str(Path(__file__).parent))
from night_glass import tubing, bounce, tube_profile

model = sys.argv[sys.argv.index('--') + 1]
out = repo / 'runtime/nightlife' / model
shelving = model in ("cabinet","stemware","service")
studio = Studio(out, .82 if model == "counter" else 3.43 if model == "pendant" else 2.7 if shelving or model in ('bolt','martini') else 2.794 if model == 'cage' else 2.305)
lathe, ring, post, oval, sweep, box = (studio.rig[a] for a in ('lathe', 'ring', 'post', 'oval', 'sweep', 'box'))
brass, trim, silver = 'b28234', 'e4b85c', 'acc5d5'
steel = 'a9c2d3'
black, merlot, nickel, teal = '211b2a', '801339', '47545e', '186c70'
glass = ['dfbb73', 'e19057', 'dd5462', 'ae3763', '67253f']
lit = [(1.37,1.08,.64), (1.32,.68,.175), (1.21,.17,.13), (.61,.086,.16), (.195,.028,.079)]
bulbs = ['a2bbc1', 'e96545', '2fcabc']
lamps = [(.77,1.05,1.38), (1.48,.21,.115), (.15,1.14,1.01)]

bottles = {
    'w': ('284c23', .389, .049, '8e1726'),
    'c': ('43531e', .433, .057, 'c59b4e'),
    'b': ('633215', .312, .062, '291e20'),
    'q': ('392032', .263, .069, '381924'),
    'd': ('1d354f', .349, .053, 'adb4ac'),
    'r': ('24423c', .416, .044, '242023'),
}
profiles = {
    'w': [(.58,1),(.64,.99),(.686,.89),(.71,.46),(.734,.33)],
    'c': [(.41,1),(.52,.96),(.61,.78),(.70,.39),(.78,.32)],
    'b': [(.51,1),(.56,1),(.60,.94),(.625,.49),(.66,.38),(.73,.38)],
    'q': [(.25,1),(.42,1),(.53,.95),(.62,.81),(.69,.46),(.74,.32)],
    'd': [(.58,1),(.623,1),(.647,.92),(.674,.42),(.72,.39)],
    'r': [(.36,1),(.51,.91),(.63,.65),(.70,.38),(.83,.31)]
}
glass_colors = [value[0] for value in bottles.values()]

def code(material):
    return material.name.split()[-1].split('.')[0]

def finish(material):
    key = code(material)
    if key in (brass, trim): return studio.finish(material, 62, .83, .016)
    if key in (silver, steel): return studio.finish(material, 79, .92, .007)
    if key in glass_colors or key=='a1ceda': return studio.finish(material, 76, .64, .001)
    if key == nickel: return studio.finish(material, 51, .42, .019)
    if key in (black, merlot, teal): return studio.finish(material, 42, .24, .011)
    f = studio.finish(material, 38, .36, .006)
    if model == 'camera' and phase == 1:
        if key == 'fffcde': f[18:22] = [2.4,2.2,1.83,.98]
        if key == silver: f[18:22] = [.66,.77,.94,.86]
    if phase >= 0:
        if key == 'ff2884': f[18:22] = [1.4,.036,.35,.92]
        if key in glass: f[18:22] = [*lit[(glass.index(key) - phase) % 5], .86]
        if key in bulbs: f[18:22] = [*lamps[bulbs.index(key)], .87]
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
        if key == 'a45a77':
            u,v,h = local[mask,3:].T
            reflection_band = np.exp(-((u+.42*v-.67)/.17)**2)
            color[mask] *= (.79+.47*reflection_band)[:,None]
            props[mask,18:21] += (.065*reflection_band)[:,None]*[1.,.74,.81]
        elif key == '322039':
            u,v,h = local[mask,3:].T
            window = np.exp(-((u+.42*h-.82)/.19)**2)
            props[mask,18:21] += ((.012+.074*window)*(.24+.76*h))[:,None]*[.74,.65,.88]
        elif key == 'a1ceda':
            az = longitude[mask]
            facing = np.clip(normal[mask] @ view,0,1)
            rim = (1-facing)**2
            color[mask] = [.058,.023,.052]
            glint = np.maximum(0,np.cos(az*3-.32))**44
            props[mask,18:21] = (rim*.88+glint*1.12+.043+.12*room[mask]**2)[:,None]*[.76,.86,1.]
        elif key in glass_colors:
            u,v,h = local[mask,3:].T
            facing = np.clip(normal[mask] @ view,0,1)
            edge = (1-facing)**3
            color[mask] *= ((.21 + 1.24*facing**2 + .82*(h>.68)) * (.56+.44*room[mask]))[:,None]
            az = longitude[mask]
            shoulder = np.exp(-((h-.69)/.094)**2)
            line = np.maximum(0,np.cos(az-.58))**62
            props[mask,18:21] = (.19*edge + (.34+.73*shoulder)*line + .082*panes[mask]*room[mask]
                + .19*np.exp(-((h-.056)/.027)**2)*facing
                + .46*np.maximum(0,np.cos(az+1.6))**26*(h<.65)*(h>.08))[:,None]*[1.,.98,.89]
            index = glass_colors.index(key)
            paper = np.array([[.73,.65,.46],[.61,.48,.21],[.86,.8,.68],[.24,.037,.024],
                              [.54,.62,.65],[.69,.67,.5]])[index]
            angle = np.arctan2(u-.5,.5-v) + (.17,-.41,.63,-.52,.05,-.8)[index]
            height = (h-(.34,.31,.33,.32,.4,.27)[index])/(.14,.095,.16,.12,.13,.09)[index]
            label = (abs(angle)<.86)&(abs(height)<1)
            if index in (1,3): label &= (angle/.86)**2+height**2 < 1
            ink = (abs(height+.44)<.09)|((abs(height-.27)<.22)&(abs(angle)<.38))
            shade = np.where(ink,.24,.89) * (.65+.35*facing)
            color[mask] = np.where(label[:,None],shade[:,None]*paper,color[mask])
            props[mask,18:21] *= np.where(label,.07,1.)[:,None]
        elif key in (brass, trim, nickel):
            if shelving or model == 'counter':
                window = np.maximum(0,np.cos(longitude[mask]*3+.6))**18
                props[mask,18:21] += (.23*window*room[mask])[:,None]*[1.,.79,.49]
            color[mask] *= (.39*room[mask]**2 + 2.45*panes[mask])[:,None]
        elif key in (black,merlot,teal):
            color[mask] *= (.67 + .3*room[mask] + .62*panes[mask])[:,None]
            if shelving or model == 'counter':
                props[mask,18:21] += (.028*room[mask]*panes[mask])[:,None]*[.91,.73,1.]
            if key == black and model == 'stack':
                grain = np.sin(local[mask,:3]*np.array([192,207,167])).prod(axis=1)
                color[mask] *= (.91+.52*grain[:,None])
            if key == merlot and model == 'camera':
                color[mask] *= (.84+.24*np.cos(local[mask,:3]*173).prod(axis=1)[:,None])
        elif key == '302c42':
            u,v = local[mask,3],local[mask,5]
            mesh = np.cos((u+v)*74)*np.cos((u-v)*74)
            color[mask] *= np.where(mesh>.08,.23,1.9)[:,None]
        elif key == '252031':
            u,v = local[mask,3],local[mask,4]
            diamond = np.sin((u+v)*85)*np.sin((u-v)*85)
            color[mask] *= (.66+.74*(diamond>.27))[:,None]
        elif key in (silver, steel):
            az, elevation = longitude[mask], reflection[mask,2]
            window = np.cos(az*5.0+.56) > .71
            sky = np.interp(elevation,[-1,-.38,-.16,-.05,.08,.23,.29,.45,.65,1],
                            [.045,.095,.013,.028,.24,.055,.035,.43,.126,.041])
            strip = window*(elevation > -.18)*(elevation < .51)
            rim = np.maximum(0,np.cos(az*11))**9
            color[mask] *= (.009+sky+1.42*strip+.36*rim)[:,None]
            if model == 'camera' and phase == 1 and key == silver:
                color[mask] += (.48+np.maximum(0,normal[mask,1])**2)[:,None]*[.63,.8,1.06]
            elif phase >= 0 and model != 'camera':
                coral = (np.cos(az*3+.4)>.42)*(elevation<-.28)
                sea = (np.cos(az*3+.4)<-.53)*(elevation<-.12)
                color[mask] += coral[:,None]*[.76,.106,.066]+sea[:,None]*[.014,.341,.49]
            if model in ('ball','pendant'):
                glint = np.maximum(0,np.cos(az*8+.4))**24
                color[mask] += (glint*np.exp(-((elevation-.23)/.23)**2))[:,None]*[2.3,2.1,1.84]
                color[mask] += (.13*panes[mask]*(elevation<.02))[:,None]*[.62,.12,.87]
        elif key in ('ff2884', bulbs[2]) and (shelving or model in ('bolt','martini')):
            tint = (1.7,.009,.29) if key == 'ff2884' else (.012,1.08,1.46)
            facing = tube_profile(x[mask], normal[mask] @ view)
            tubing(props, mask, facing, tint, phase >= 0, accent=shelving)
            if phase >= 0: emitters |= mask
            else: color[mask] *= .42
        elif key in glass + bulbs and phase >= 0:
            facing = np.maximum(normal[mask] @ view, 0)
            color[mask] += (.92*facing**5)[:,None]
    bounce(x, props, emitters)
    return color, fine

def fair(obj, n=2):
    mod = obj.modifiers.new('Polish', 'SUBSURF')
    mod.levels = mod.render_levels = n
    return obj

def turn(name, profile, mat):
    return fair(lathe(name, 0, 0, profile, mat), 2)

def band(name, z, radius, width, mat, n=2):
    return fair(ring(name, (0,0,z), radius, width, mat), n)

def tube(name, points, r, mat, closed=False):
    return fair(sweep(name, points, r, mat, closed), 2)

def gilded_cage():
    for z, w, h, m, b in [(.028,.958,.056,black,.012),(.073,.956,.038,brass,.012),
                           (.158,.937,.145,merlot,.024),(.232,.964,.033,brass,.009),
                           (.267,.972,.046,black,.008),(.293,.969,.018,trim,.006),
                           (.308,.932,.018,'252031',.005)]:
        fair(box('Podium', (0,0,z), (w,w,h), m,b), 2)
    for r, t, m in [(.348,.009,brass),(.306,.006,trim),(.171,.009,brass)]:
        band('Dance mark', .316, r, t, m, 2)
    fair(post('Center spot',(0,0,.316),.154,.006,glass[0]),2)
    for x in [-.432,.432]:
        for y in [-.432,.432]:
            fair(post('Upright',(x,y,1.448),.035,2.29,brass), 2)
            for z in [.318,2.39]:
                fair(lathe('Newel',x,y,[(z,.046),(z+.012,.05),(z+.043,.05),(z+.053,.039),
                    (z+.166,.04),(z+.178,.048),(z+.199,.048),(z+.209,.036)],black),2)
                for pos in [.034,.175]:
                    fair(ring('Ferrule',(x,y,z+pos),.047,.009,trim),2)
    for i in range(4):
        a = i * pi/2
        def at(x, y, z): return (x*cos(a)-y*sin(a), x*sin(a)+y*cos(a), z)
        def rail(name,depth,z,w,h,m):
            fair(box(name,at(0,-.441,z),(w,depth,h),m,.009,(0,0,a)),2)
        rail('Picture rail',.074,2.595,.94,.068,black)
        rail('Ledge',.086,2.642,.96,.029,brass)
        rail('Hanging lip',.058,2.556,.94,.02,trim)
        for end in (-.38,.38):
            for z in (.16,2.592):
                fair(oval('Rivet',at(end,-.484,z),(.032,.026,.032),silver),2)
        for j in range(9):
            b = (j-4)*.095
            fair(oval('Footlight',at(b,-.473,.16),(.064,.064,.073),glass[(j+i*9)%5]),2)
        for j in range(5):
            fair(oval('Running light',at((j-2)*.11,-.48,2.598),(.044,.044,.044),glass[j]),2)
        if i != 2:
            for x in [-.154,.154]:
                fair(post('Grip',at(x,-.441,1.442),.019,2.277,trim),2)
                for z in [.366,2.517]:
                    fair(post('Socket',at(x,-.441,z),.034,.095,nickel),2)
                    for h in (-.039,.039):
                        fair(ring('Clamp',at(x,-.441,z+h),.034,.009,trim),1)
        else:
            for j in range(-3,4):
                height = .179-abs(j)*.032
                fair(box('Marquee', at(j*.061,-.448,2.615+height/2),
                     (.062,.05,height),trim if j % 2 == 0 else brass,.009,(0,0,a)),2)
            fair(oval('Cabochon',at(0,-.483,2.703),(.1,.06,.113),bulbs[1]),2)
    for y in [-.15,.15]:
        fair(post('Crossbar',(0,y,2.600),.018,.896,trim,angle=(0,pi/2,0)),2)

def mirror_tiles(center=1.821, scale=1):
    points, faces = [], []
    def point(r, a, b):
        r *= scale
        return r*cos(b)*cos(a), r*cos(b)*sin(a), center+r*sin(b)
    for k in range(-7,7):
        a,b = (k+.022)*pi/16,(k+.978)*pi/16
        for j in range(32):
            h = j+max(0,phase)/5
            left,right = (h+.025)*tau/32,(h+.975)*tau/32
            s = len(points)
            for r in [.398,.413]:
                points.extend([point(r,left,a), point(r,right,a), point(r,right,b), point(r,left,b)])
            faces.append((s+4,s+5,s+6,s+7))
            for i in range(4):
                first,second = s+i, s+(i+1)%4
                faces.append((first,second,second+4,first+4))
    mesh = bpy.data.meshes.new('Mirrors')
    mesh.from_pydata(points,[],faces)
    mesh.update()
    obj = bpy.data.objects.new('Silvered glass',mesh)
    studio.scene.collection.objects.link(obj)
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.context.view_layer.update()
    studio.rig['finish']('Silvered glass', silver, obj.dimensions, bevel=.00145)

def mirror_ball():
    turn('Foot',[(0,.259),(.012,.311),(.02,.322),(.048,.323),(.06,.308),(.07,.292),(.074,.262)],black)
    band('Edge',.054,.302,.017,brass,3)
    turn('Plinth',[(.06,.251),(.083,.271),(.123,.243),(.145,.228),(.153,.202)],teal)
    band('Apron',.14,.216,.013,trim,3)
    turn('Bell',[(.143,.209),(.167,.202),(.204,.167),(.211,.153),(.235,.15),(.284,.098),(.315,.097)],black)
    for z,r,w in [(.219,.148,.014),(.329,.106,.019),(.977,.107,.016),(1.095,.175,.012)]:
        band('Rolled rim',z,r,w,brass,3)
    turn('Housing',[(.342,.091),(.361,.09),(.941,.09),(.949,.104),(.981,.102),(1.025,.15),
        (1.045,.176),(1.106,.18),(1.145,.147),(1.18,.103),(1.19,.087)],teal)
    for j in range(10):
        a=tau*j/10
        fair(post('Reed',(.09*cos(a),.09*sin(a),.645),.012,.588,nickel),2)
    band('Pilot lamp',1.064,.177,.019,bulbs[0],3)
    turn('Drive',[(1.177,.095),(1.23,.093),(1.251,.071),(1.36,.063),(1.405,.108),(1.435,.11)],brass)
    band('Drive collar',1.25,.085,.014,black,3)
    for j in [-1,1]:
        tube('Lamp flex',[(j*.15,-.065,1.029),(j*.215,-.09,.959),
            (j*.344,-.06,.959),(j*.495,0,1.029),(j*.503,.025,1.168)],.014,black)
        fair(post('Pivot',(j*.452,.025,1.245),.033,.207,nickel,angle=(pi/2,0,0)),2)
        fair(oval('Wing nut',(j*.452,-.09,1.245),(.082,.036,.048),trim),2)
        tube('Goose neck',[(j*.12,0,1.067),(j*.235,.022,1.059),
            (j*.387,.026,1.134),(j*.461,.025,1.204)],.029,brass)
        angle = (0,-.52*j,0)
        fair(post('Pinspot',(j*.452,.025,1.245),.064,.208,black,.102,angle),2)
        fair(ring('Lens collar',(j*.404,.025,1.324),.099,.014,nickel,angle),3)
        fair(post('Gel',(j*.396,.025,1.34),.091,.02,bulbs[1 if j>0 else 2],angle=angle),2)
        fair(oval('Lock',(j*.449,.108,1.245),(.048,.047,.048),trim),3)
    fair(oval('Backing',(0,0,1.821),(.808,.808,.808),black),2)
    mirror_tiles()
    band('Equator',1.821,.41,.006,nickel,3)
    turn('Cap',[(2.212,.092),(2.231,.098),(2.243,.086),(2.252,.056),(2.265,.042),(2.276,.03)],nickel)
    fair(oval('Bearing',(0,0,2.273),(.074,.074,.061),brass),2)

def big_flash():
    front = (-pi/2,0,0)
    for j in range(3):
        a = j*tau/3 + .28
        for z, h, radius, r2, material in [
            (.048,.075,.039,.037,black),(.089,.035,.038,.033,brass),
            (.333,.5,.023,.032,steel),(.577,.077,.057,.051,brass),
            (.62,.026,.057,.057,trim),(.876,.56,.05,.058,merlot),
            (1.116,.075,.061,.061,brass)]:
            reach = .458-.32*z
            fair(post('Tripod', (reach*cos(a),reach*sin(a),z),radius,h,material,r2,(0,-.31,a)),2)
        fair(post('Tension screw',(.33*cos(a),.33*sin(a),.583),.026,.111,nickel,angle=(0,pi/2,a)),2)
        fair(oval('Key',(.398*cos(a),.398*sin(a),.583),(.067,.064,.043),trim),2)
        tube('Brace',[(.328*cos(a),.328*sin(a),.418),(.16*cos(a),.16*sin(a),.492),(0,0,.54)],.012,nickel)
    turn('Head',[(.51,.026),(.536,.046),(.56,.044),(.588,.034),(1.004,.034),
        (1.045,.076),(1.068,.163),(1.124,.175),(1.153,.125),(1.21,.113)],black)
    band('Rim',1.139,.152,.016,brass,3)
    fair(box('Bed',(0,.028,1.232),(.587,.645,.079),merlot,.026),2)
    fair(box('Runner',(0,.036,1.27),(.56,.635,.019),brass),2)
    fair(box('Film holder',(0,-.123,1.481),(.562,.312,.448),merlot,.037),2)
    for y in [-.251,.009]:
        fair(box('Binding',(0,y,1.485),(.57,.03,.454),brass),2)
    for j in range(5):
        fair(box('Pleat',(0,.052+j*.047,1.466),(.455-.009*j,.07,.372-.009*j),black,.032),2)
    fair(box('Shutter board',(0,.273,1.466),(.455,.069,.389),brass,.012),2)
    fair(box('Bezel',(0,.309,1.466),(.408,.025,.338),merlot,.012),2)
    for y, r, depth, tint in [(.33,.159,.05,nickel),(.373,.13,.06,black),
            (.401,.138,.04,brass),(.436,.148,.053,black),(.461,.101,.01,'114263')]:
        fair(post('Lens barrel',(0,y,1.46),r,depth,tint,angle=front),2)
    for y,r,tint in [(.36,.138,trim),(.438,.151,nickel),(.467,.119,brass),(.469,.094,nickel)]:
        fair(ring('Lens collar',(0,y,1.46),r,.011,tint,front),3)
    fair(oval('Optical glass',(0,.464,1.46),(.154,.036,.154),'102233'),3)
    fair(oval('Catchlight',(.034,.482,1.502),(.042,.012,.034),'8cc8df'),2)
    for x in [-.18,.18]:
        for z in [1.315,1.609]:
            fair(oval('Escutcheon pin',(x,.325,z),(.031,.016,.031),trim),2)
    fair(box('Back plate',(0,-.29,1.476),(.407,.038,.295),black,.014),2)
    for j in range(3):
        z=1.539-j*.058
        tube('Chevron',[(-.147,-.314,z),(-.019,-.314,z-.046),(0,-.314,z-.05),
            (.019,-.314,z-.046),(.147,-.314,z)],.011,brass)
    for x in (-.18,.18):
        for z in (1.36,1.59):
            fair(oval('Screw',(x,-.313,z),(.029,.022,.029),silver),2)
    fair(post('Winding knob',(.142,.147,1.689),.056,.058,nickel),2)
    fair(ring('Dial',(.142,.147,1.714),.053,.011,trim),2)
    fair(box('Viewfinder',(.155,-.138,1.759),(.144,.23,.144),black,.023),2)
    for y in [-.254,-.02]:
        fair(ring('Eye cup',(.155,y,1.759),.056,.011,brass,front),2)
    fair(post('Socket',(-.144,-.088,1.809),.058,.229,brass),2)
    reflector=fair(lathe('Reflector',0,0,[(-.126,.028),(-.123,.067),(-.098,.131),(-.068,.202),
        (.011,.261),(.026,.269),(.036,.265),(.037,.252),(.009,.239),
        (-.044,.18),(-.084,.11),(-.098,.057),(-.099,.028)],silver),3)
    reflector.location=(-.144,-.079,2.053)
    reflector.rotation_euler=front
    fair(ring('Dish lip',(-.144,-.047,2.053),.263,.014,trim,front),3)
    fair(post('Cap',(-.144,-.198,2.053),.082,.104,nickel,angle=front),2)
    fair(oval('Bulb',(-.144,-.061,2.053),(.178,.246,.178),'fffcde' if phase == 1 else 'edd8ab'),3)
    for j in [-1,1]:
        fair(ring('Chrome button',(j*.285,-.092,1.458),.084,.016,brass,(0,pi/2,0)),3)
        fair(oval('Timer',(j*.29,-.092,1.458),(.065,.136,.136),bulbs[1] if phase == 0 else '540d1f'),2)
    tube('Cable',[(-.144,-.242,2.052),(-.284,-.278,1.956),(-.37,-.31,1.546),
        (-.383,-.224,1.306),(-.366,-.043,1.325),(-.314,-.09,1.427)],.016,black)

def stack():
    def block(name, x, y, z, w, d, h, color, bevel=.008):
        fair(box(name, (x,y,z), (w,d,h), color, bevel), 2)
    for side in (-1,1):
        for face in (-1,1):
            fair(post('Rubber foot',(side*.36,face*.258,.028),.064,.056,'100e17'),2)
        block('Jack plate',side*.455,0,1.115,.022,.274,.175,nickel)
        for y in (-.068,.068):
            fair(ring('Jack',(side*.473,y,1.115),.036,.01,steel,(0,pi/2,0)),2)
            fair(post('Plug',(side*.477,y,1.115),.023,.045,black,angle=(0,pi/2,0)),2)
        tube('Patch cable',[(side*.488,-.068,1.115),(side*.49,-.078,.98),
            (side*.488,-.162,.705),(side*.488,-.123,.266),(side*.487,.079,.208),
            (side*.49,.14,.322),(side*.488,.096,.76),(side*.488,.068,1.115)],.013,'b52b39')
        for z in (1.856,1.894,1.932):
            block('Cooling slot',side*.459,0,z,.009,.265,.022,'080617',.003)
    for z, h in [(.48,.92),(1.37,.84),(2.035,.467)]:
        block('Buffalo vinyl',0,0,z,.91,.688,h,black,.038)
        for side in (-1,1):
            for face in (-1,1):
                block('Corner guard',side*.426,face*.321,z,.051,.056,h-.04,nickel)
                for end in (-1,1):
                    block('Flight trim',side*.423,face*.317,z+end*(h*.5-.061),.086,.092,.096,silver)
            block('Recessed handle',side*.456,0,z,.017,.24,.135,'090615')
            block('Grip',side*.472,0,z,.028,.181,.036,nickel)
    for side in (-1,1):
        for z,r in [(.484,.346),(1.32,.279)]:
            for d,rad,t,c in [(.342,1,.032,nickel),(.374,.918,.019,silver),(.379,.832,.022,bulbs[2] if z<1 else 'ff2884'),(.359,.7,.038,'151128'),(.389,.385,.012,nickel)]:
                fair(ring('Rolled surround',(0,side*d,z),rad*r,t,c,(pi/2,0,0)),3)
            fair(oval('Graphite cone',(0,side*.325,z),(1.53*r,.119,1.53*r),'302c42'),2)
            fair(oval('Dust cap',(0,side*.385,z),(.68*r,.112,.68*r),steel),2)
            for i in range(8):
                a=tau*(i+.5)/8
                fair(oval('Bolt',(cos(a)*r,side*.375,z+sin(a)*r),(.029,.025,.029),silver),1)
        for x in (-.312,.312):
            fair(ring('Tweeter',(x,side*.35,1.653),.069,.016,silver,(pi/2,0,0)),2)
            fair(oval('Silk dome',(x,side*.35,1.653),(.091,.059,.091),black),2)
        block('Ruby badge',0,side*.353,1.699,.235,.026,.057,'ff2884')
        block('Analyzer',0,side*.342,2.035,.776,.028,.387,'080617')
        for x in range(7):
            level = (4,2,3,5,4,2,1)[x] if phase == 0 else (1 + (x*3+phase*(2+x%2)+x*x)%5 if phase>0 else 0)
            for k in range(5):
                c = [bulbs[2],bulbs[2],bulbs[0],'ff2884',bulbs[1]][k] if k<level else '271c30'
                block('Meter',(x-3)*.103,side*.364,1.901+k*.067,.085,.024,.044,c)
        for z in (.947,1.798,2.24):
            block('Pinstripe',0,side*.349,z,.792,.032,.022,nickel)

def pendant():
    fair(oval('Backing',(0,0,2.52),(.941,.941,.941),black),4)
    mirror_tiles(2.52,1.165)
    band('Equator',2.52,.48,.007,nickel,4)
    for sign in (-1,1):
        band('Hub',2.52+sign*.461,.105,.021,brass,4)
        fair(oval('Boss',(0,0,2.52+sign*.472),(.19,.19,.09),silver),4)
    for i in range(5):
        fair(ring('Link',(0,0,3.04+i*.065),.039,.011,trim,(pi/2,0,i*pi/2)),3)
    turn('Motor',[(3.317,.05),(3.34,.116),(3.39,.132),(3.415,.148)],black)
    band('Bearing',3.342,.112,.014,nickel,2)
    for i in range(6):
        a = i*tau/6
        fair(oval('Mounting screw',(.132*cos(a),.132*sin(a),3.395),(.036,.036,.029),steel),2)
    band('Trim',3.37,.13,.01,brass,4)

def counter():
    wine = '511934'
    for z,w,h,c in [(.047,.916,.094,black),(.104,.968,.032,brass),(.416,.93,.608,wine),
                    (.718,.975,.041,black),(.747,.996,.03,trim),(.786,1,.064,'a45a77')]:
        fair(box('Carcass',(0,0,z),(w,w,h),c,.012),2)
    for i in range(4):
        angle = i*pi/2
        def at(x,y,z):
            return (x*cos(angle)-y*sin(angle), x*sin(angle)+y*cos(angle),z)
        def panel(name,x,z,w,h,c):
            fair(box(name,at(x,-.471,z),(w,.031,h),c,.007,(0,0,angle)),2)
        for z in (.148,.679):
            panel('Moulding',0,z,.967,.044,wine)
            tube('Rolled edge',[at(-.467,-.486,z),at(.467,-.486,z)],.008,brass)
        for x in (-.439,.439):
            panel('Stile',x,.414,.071,.51,wine)
        for j in range(16):
            x = (j-7.5)*.05
            fair(post('Reeding',at(x,-.466,.415),.015,.475,merlot),2)
        if i==0:
            panel('Door seam',0,.412,.016,.509,black)
            for x in (-.067,.067):
                for z in (.221,.603):
                    fair(post('Hinge',at(.393*(1 if x>0 else -1),-.483,z),.014,.078,brass),2)
                tube('Pull',[at(x,-.472,.356),at(x,-.51,.371),at(x,-.51,.482),at(x,-.472,.497)],.016,trim)
                for z in (.356,.497):
                    fair(oval('Rosette',at(x,-.481,z),(.054,.054,.054),brass),2)

def cabinet():
    def block(z,w,d,h,c,y=.25):
        fair(box('Lacquer',(0,y,z),(w,d,h),c,.008),2)
    block(1.235,.994,.064,2.46,black,.459)
    block(.132,.984,.415,.256,black,.277)
    block(.052,.98,.46,.085,black)
    block(.169,.877,.04,.142,black,.062)
    block(.07,.99,.474,.025,brass)
    block(2.422,.948,.438,.116,black)
    block(2.48,.997,.477,.021,black)
    block(2.461,.981,.466,.017,brass)
    block(2.375,.977,.47,.026,black)
    block(2.394,.96,.46,.014,trim)
    block(.169,.838,.021,.113,'322039',.035)
    for z in (.108,.231):
        block(z,.868,.048,.019,merlot,.027)
    for x in (-.086,.086):
        fair(oval('Escutcheon',(x,.019,.17),(.051,.031,.061),brass),2)
    tube('Bail',[(-.086,.016,.17),(-.081,-.021,.151),(0,-.024,.139),(.081,-.021,.151),(.086,.016,.17)],.012,trim)
    block(.241,.97,.48,.034,black)
    for x in (-.446,.446):
        for z in (.154,2.426):
            fair(box('Corner block',(x,.042,z),(.096,.096,.128),black,.012),2)
            fair(post('Socket',(x,.042,z),.038,.115,brass),2)
    layouts = {
        'cabinet': ('bbqdw','rwwcrd','ccbrw'),
        'stemware': ('gggg','wwgbb','gggg'),
        'service': ('scbw','bqsrd','cwgg')
    }
    for i,z in enumerate([.289,.99,1.69]):
        block(z,.995,.47,.066,black)
        block(z+.028,.916,.414,.014,merlot)
        for x in (-.469,.469):
            fair(post('Ferrule',(x,.044,z+.018),.034,.112,brass),2)
            fair(ring('Collar',(x,.044,z+.066),.034,.007,trim),2)
        tube('Shelf light',[(-.456,.009,z),(.456,.009,z)],.011,'ff2884')
        block(z+.052,.977,.03,.021,trim,.037)
        block(z+.62,.904,.04,.039,glass[0],.401)
        block(z+.609,.914,.082,.021,brass,.387)
        block(z+.34,.895,.011,.59,'322039',.418)
        for x in (-.409,.409):
            fair(box('Mirror bead',(x,.405,z+.337),(.023,.026,.566),nickel,.006),2)
        block(z+.083,.832,.032,.024,brass,.404)
        for x in (-.434,.434):
            tube('Bracket',[(x,.13,z-.031),(x,.29,z-.14),(x,.4,z-.17)],.014,brass)
        row = layouts[model][i]
        spacing = .872/len(row)
        for j,kind in enumerate(row):
            x = (j-(len(row)-1)*.5)*spacing + .009*sin(3*j+i)
            y = .215 + (.054,-.032,.081,-.051,.018)[(i+2*j)%5]
            a = z+.035
            def vessel(name,profile,c,n=2):
                fair(lathe(name,x,y,[(a+h,r) for h,r in profile],c),n)
            if kind == 'g':
                a = z+.642
                fair(box('Stem rack',(x,.251,a),(.153,.35,.024),brass,.008),2)
                vessel('Stem and foot',[(-.20,.016),(-.183,.009),(-.061,.007),(-.031,.014),(-.024,.047),(-.019,.048),(-.016,.043)],'a1ceda')
                fair(ring('Foot',(x,y,a-.022),.048,.006,silver),2)
                if i == 0:
                    bowl = [(-.307,.087),(-.302,.086),(-.197,.016),(-.185,.009)]
                else:
                    bowl = [(-.34,.055),(-.331,.056),(-.26,.072),(-.216,.061),(-.19,.024),(-.18,.009)]
                vessel('Bowl',bowl,'a1ceda')
                low, radius = bowl[0]
                fair(ring('Crystal rim',(x,y,a+low),radius,.006,silver),2)
                continue
            if kind == 's':
                vessel('Shaker',[(0,.054),(.016,.061),(.241,.081),(.252,.087),(.262,.087),
                    (.274,.081),(.323,.068),(.335,.038),(.351,.042),(.389,.041)],steel,3)
                fair(ring('Strainer',(x,y,a+.257),.086,.006,nickel),2)
                continue
            c,h,r,cap = bottles[kind]
            shape = [(0,.72),(.013,.93),(.048,1),(.082,1)] + profiles[kind]
            neck = shape[-1][1]
            shape += [(.92,neck),(.94,neck*1.17),(.955,neck*1.17),(.96,neck)]
            if kind in ('d','b'):
                sections = []
                for t,radius in shape:
                    power = .45 if t < .64 else 1
                    def edge(v):
                        return r*radius*np.sign(v)*abs(v)**power
                    sections.append([(x+edge(cos(k*tau/32)),y+.86*edge(sin(k*tau/32)),a+t*h) for k in range(32)])
                fair(studio.rig['loft']('Flask',sections,c,smooth=True),2)
            else:
                vessel('Bottle',[(t*h,r*radius) for t,radius in shape],c)
            if kind == 'q':
                vessel('Stopper',[(.92*h,.022),(h,.019),(h+.009,.035),(h+.032,.031),(h+.041,.016)],trim)
                fair(ring('Collar',(x,y,a+.83*h),.023,.006,brass),2)
            else:
                lip = r*neck+.005
                seal = .72 if kind == 'c' else .86 if kind=='w' else .928
                vessel('Capsule',[(h*seal,lip),(.939*h,lip),(.954*h,lip+.003),(h,lip+.003),(h+.004,lip)],cap)
                fair(ring('Crimp',(x,y,a+h*seal),lip,.003,trim if kind in ('c','w') else nickel),2)
    for x in (-.469,.469):
        fair(post('Rail',(x,.044,1.323),.021,2.149,brass),2)
        fair(post('Reed',(x,.402,1.323),.023,2.149,trim),2)

    for part in set(studio.scene.objects) - studio.initial:
        part.location.y -= .29

def sign():
    pink, ice = 'ff2884', bulbs[2]
    def stroke(points, color, y=.106, radius=.031):
        for x,z in dict.fromkeys((points[0],points[-1])):
            back = .26 - .31*abs(x)
            fair(post('Insulator',(x,(y+back)/2,z),.018,back-y+.025,nickel,angle=(pi/2,0,0)),1)
            fair(ring('Socket',(x,y+.016,z),radius+.006,.009,brass,(pi/2,0,0)),1)
        for p,q in zip(points,points[1:]):
            tube('Bent glass',[(p[0],y,p[1]),(q[0],y,q[1])], radius, color)
        for x,z in points:
            fair(oval('Elbow',(x,y,z),(2*radius,)*3,color),2 if model == 'bolt' else 1)
    for z,w,d,h,c in [(.085,.97,.55,.16,black),(.168,.96,.53,.024,brass),(.22,.91,.465,.081,merlot),(.268,.92,.477,.026,trim)]:
        fair(box('Base',(0,.217,z),(w,d,h),c,.009),2)
    for k in range(-3,4):
        h = 2.32-abs(k)*.185
        y = .323-abs(k)*.042
        fair(box('Fin',(k*.137,y,.28+h/2),(.131,.124,h),black,.015),3)
        fair(box('Edge',(k*.137,y-.068,.28+h/2),(.021,.017,h-.05),brass,.005),2)
        fair(box('Crown',(k*.137,y,.28+h),(.131,.14,.05),trim,.01),2)
        fair(box('Footlight',(k*.137,y-.074,.37),(.122,.026,.057),ice,.006),2)
    fair(box('Transformer',(0,.401,.56),(.34,.078,.31),nickel,.025),2)
    for z in (.51,.56,.61):
        fair(box('Vent',(0,.442,z),(.23,.015,.022),black,.004),1)
    tube('Conduit',[(0,.41,.42),(0,.414,.32),(.11,.41,.282),(.14,.41,.235)],.014,black)
    for j in (-1,1):
        for z in (.54,1.88):
            fair(oval('Stud',(.39*j,.101,z),(.068,.056,.068),trim),4)
    if model == 'bolt':
        stroke([(.046,2.25),(-.39,1.36),(-.035,1.36),(-.255,.68),(.39,1.605),(.06,1.605),(.31,2.25),(.046,2.25)],pink,.054,.036)
        stroke([(-.376,.865),(-.27,1.077)],ice)
        stroke([(-.398,1.76),(-.235,2.088)],ice)
        stroke([(.174,.977),(.396,1.29)],ice)
        stroke([(.35,2.01),(.277,1.87)],ice)
    else:
        stroke([(-.421,1.862),(.421,1.862),(0,1.33),(-.421,1.862)],ice,.065)
        stroke([(0,1.33),(0,.826)],ice)
        stroke([(-.252,.815),(.252,.815)],ice)
        stroke([(-.25,1.703),(.25,1.703)],pink)
        stroke([(-.072,1.521),(.276,2.171)],glass[0],.022,.015)
        fair(oval('Olive',(.076,.014,1.79),(.158,.115,.158),bulbs[1]),4)

for phase in ([0] if model == 'counter' or '--study' in sys.argv else [-1,0] if shelving or model in ('bolt','martini') else [-1,0,1] if model == 'camera' else [-1,0,1,2,3,4]):
    if model == 'cage': gilded_cage()
    elif model == 'pendant': pendant()
    elif model == 'counter': counter()
    elif shelving: cabinet()
    elif model in ('bolt','martini'): sign()
    elif model == 'stack': stack()
    elif model == 'ball': mirror_ball()
    elif model == 'camera': big_flash()
    else: raise ValueError(model)
    if phase == 0 and '--save' in sys.argv:
        title = 'The Gilded Cage' if model == 'cage' else 'The Looking Glass' if model == 'ball' else 'Sound Barrier' if model == 'stack' else 'The Big Flash' if model == 'camera' else model.title()
        bpy.ops.wm.save_as_mainfile(filepath=str(out/f'{title}.blend'),compress=True)
    studio.render(model+str(phase+1), finish, pigment)
