"""Generate the six original Aurum chessmen. Blender 4.3+, run from project root:
blender -b -t 4 --factory-startup --python tools/carve.py
Z up here; the exported set uses Godot units, one board square = 1.
"""
import bpy
from math import sin, cos, radians, pi, tau, sqrt, exp
from mathutils import Vector, Matrix
from pathlib import Path
import sys

OUT = Path(__file__).resolve().parent.parent / "assets/pieces"
OUT.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
BODY, BRASS, INK, LINER = [bpy.data.materials.new(name) for name in ["Porcelain","Aureate","Onyx","Antique"]]
objects = []

def activate(obj):
    for other in bpy.context.selected_objects:
        other.select_set(False)
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj

def mesh(name, verts, faces, mat=BODY, smooth=True):
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts, [], faces)
    data.validate()
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    data.materials.append(mat)
    for p in data.polygons:
        p.use_smooth = smooth
    objects.append(obj)
    return obj

def apply(obj, kind, **kwargs):
    activate(obj)
    mod = obj.modifiers.new(kind,kind)
    for k,v in kwargs.items():
        setattr(mod,k,v)
    bpy.ops.object.modifier_apply(modifier=mod.name)
    return obj

def bevel(obj, size=.006, segments=3):
    apply(obj,"BEVEL",width=size,segments=segments,limit_method='ANGLE',angle_limit=.46,harden_normals=True,use_clamp_overlap=False)
    apply(obj,"WEIGHTED_NORMAL",keep_sharp=True,weight=25)
    return obj

def remove(obj):
    objects.remove(obj)
    bpy.data.objects.remove(obj,do_unlink=True)

def merge(parts):
    activate(parts[0])
    for o in parts[1:]:
        o.select_set(True)
        objects.remove(o)
    bpy.ops.object.join()
    return parts[0]

def loft(name, rings, mat=BODY, close=False):
    count=len(rings[0])
    verts=[v for r in rings for v in r]
    faces=[]
    for i in range(len(rings) if close else len(rings)-1):
        a=i*count
        b=((i+1)%len(rings))*count
        for j in range(count):
            k=(j+1)%count
            faces.append((a+j,a+k,b+k,b+j))
    if not close:
        faces.extend([tuple(reversed(range(count))), tuple(range(len(verts)-count,len(verts)))])
    return mesh(name,verts,faces,mat)

def lathe(points, mat=BODY, n=64, mod=None, name="Turned"):
    def pt(j, h,r):
        a=tau*j/n
        if mod: h,r=mod(a,h,r)
        return (r*cos(a),r*sin(a),h)
    return loft(name,[[pt(j,h,r) for j in range(n)] for h,r in points],mat)

def torus(h,r,t,mat=BRASS,n=64,m=10):
    rings=[]
    for k in range(m):
        a=tau*k/m
        rings.append([((r+t*cos(a))*cos(tau*j/n),(r+t*cos(a))*sin(tau*j/n),h+t*sin(a)) for j in range(n)])
    return loft("Band",rings,mat,True)

def ellipsoid(p,size,mat=BODY,rot=0,n=20,steps=12):
    if isinstance(size, (int,float)): size=(size,)*3
    def coord(a,b):
        x=size[0]*cos(b)*cos(a)
        y=size[1]*cos(b)*sin(a)
        z=size[2]*sin(b)
        return (p[0]+x*cos(rot)+z*sin(rot),p[1]+y,p[2]+z*cos(rot)-x*sin(rot))
    return loft("Pearl",[[coord(tau*j/n,pi*(i/steps-.5)*.994) for j in range(n)] for i in range(steps+1)],mat)

def bezier(a,b,c,d,n=10):
    def f(t,k):
        u=1-t
        return a[k]*u**3+3*b[k]*u*u*t+3*c[k]*t*t*u+d[k]*t**3
    return [tuple(f(i/n,k) for k in range(len(a))) for i in range(1,n+1)]

def plinth(scale=1.0):
    profile=[
        (.004,.308),(.005,.343),(.011,.357),(.021,.363),(.036,.363),
        (.043,.360),(.047,.351),(.052,.346),(.059,.344),
        (.066,.348),(.077,.357),(.085,.357),(.09,.353),
        (.094,.342),(.099,.341),(.103,.350),(.114,.354),
        (.127,.352),(.143,.345),(.163,.327),(.183,.299),(.2,.271),
        (.209,.256),(.216,.249),(.226,.248),(.233,.252),(.24,.261),
        (.25,.265),(.26,.262),(.268,.25),(.275,.231),(.276,.193),(.275,.04)]
    lathe([(h,r*scale) for h,r in profile])
    lathe([(.041,.354*scale),(.044,.365*scale),(.049,.368*scale),(.073,.368*scale),(.078,.365*scale),(.081,.354*scale)],BRASS)
    torus(.096,.345*scale,.004,LINER,64,6)
    torus(.22,.25*scale,.007)
    lathe([(.001,.314*scale),(.002,.34*scale),(.01,.344*scale)],INK,48)

def stem(h,r,s,cannelure=False):
    # A tangential flare into the shoulder below the head.
    a=(.262,.231*s)
    points=[a]+bezier(a,(.32,.194*s),(.41,.126*s),(h-.16,.124*s),13)
    points+=bezier(points[-1],(h-.085,.124*s),(h-.083,r*.8),(h-.052,r*.96),8)
    points += [(h-.04,r),(h-.027,r*1.01),(h-.013,r*.97),(h-.004,r*.83),(h+.018,r*.69),(h+.025,.075)]
    def groove(theta,y,x):
        if not cannelure: return y,x
        blend=max(0,min(1,(y-.29)*8,(h-.088-y)*10))
        return y,x+.007*(.5+.5*cos(theta*16))**2*blend
    lathe(points,n=96 if cannelure else 56,mod=groove)
    torus(h-.073,r*.774,.0105)
    lathe([(h-.004,r*.78),(h+.001,r*.903),(h+.007,r*.93),(h+.021,r*.93),(h+.027,r*.89),(h+.029,r*.66)],BRASS,56)

def pawn():
    plinth(.815)
    stem(.53,.19,.825)
    lathe([(.55,.142),(.56,.165),(.568,.17),(.576,.162),(.586,.122),(.596,.09)])
    ellipsoid((0,0,.741),.188,n=44,steps=26)

def rook():
    plinth(1.01)
    section=[(.255,.24),(.29,.229),(.32,.219),(.41,.203),(.57,.19),(.697,.195),(.716,.2),
             (.73,.222),(.741,.234),(.75,.235),(.76,.224),(.772,.224),
             (.786,.244),(.807,.267),(.833,.29),(.844,.3),(.852,.304),(.88,.304),
             (.887,.3),(.896,.282),(.9,.279),(.91,.287),(.918,.291),
             (.975,.291),(.981,.288),(.984,.281),(.984,.214),
             (.98,.204),(.972,.201),(.93,.201),(.923,.196),(.92,.166),(.92,.02)]
    lathe(section)
    torus(.765,.231,.012)
    lathe([(.883,.297),(.886,.307),(.89,.31),(.907,.31),(.912,.304),(.915,.286)],BRASS)
    lathe([(.919,.177),(.923,.185),(.932,.185),(.94,.161),(.943,.081),(.943,.023)],LINER)
    for k in range(6):
        a=tau*k/6
        outline=[(r*cos(a+i*.067),r*sin(a+i*.067)) for r,seq in [(.297,range(-5,6)),(.20,range(5,-6,-1))] for i in seq]
        bevel(loft("Merlon",[[(x,y,h) for x,y in outline] for h in [.968,1.125]]),.012)

def bishop():
    plinth(.975)
    stem(.832,.237,.969)
    lathe([(.843,.146),(.858,.165),(.873,.198),(.889,.207),(.9,.196),(.912,.14),(.93,.114)])
    a=(.909,.122)
    pts=[a]+bezier(a,(.973,.18),(.991,.211),(1.064,.211))
    pts+=bezier(pts[-1],(1.165,.211),(1.285,.066),(1.349,.035),14)
    head=lathe(pts)
    # Open diagonal through-cut, visible from either side.
    bpy.ops.mesh.primitive_cube_add(size=1,location=(.131,0,1.287),rotation=(0,.54,0))
    tool=bpy.context.object
    tool.dimensions=(.045,.64,.441)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    apply(head,"BOOLEAN",operation='DIFFERENCE',object=tool,solver='EXACT')
    bpy.data.objects.remove(tool,do_unlink=True)
    bevel(head,.005,2)
    torus(1.344,.043,.009)
    ellipsoid((0,0,1.399),.062,BRASS,n=32,steps=18)

def queen():
    plinth(1.065)
    stem(.998,.271,1.065,True)
    lathe([(1.011,.168),(1.03,.2),(1.04,.236),(1.054,.238),(1.065,.224),(1.079,.168),
           (1.101,.138),(1.125,.133),(1.14,.14),(1.16,.158)])
    torus(1.126,.134,.013)
    def crown(a,h,r):
        f=max(0,(h-1.245)/.24)
        wave=((1-cos(10*a))/2)**.64
        return h-.143*f*f*wave,r-.052*f*wave
    lathe([(1.13,.13),(1.166,.165),(1.207,.179),(1.26,.196),(1.308,.217),
           (1.351,.242),(1.398,.268),(1.436,.285),(1.474,.299),
           (1.483,.297),(1.487,.285),(1.476,.271),(1.411,.235),
           (1.33,.183),(1.27,.153),(1.238,.097),(1.238,.03)],n=120,mod=crown)
    lathe([(1.449,.29),(1.464,.30),(1.478,.303),(1.49,.298),(1.489,.281),(1.477,.272)],BRASS,120,crown)
    for k in range(10):
        a=tau*k/10
        ellipsoid((.297*cos(a),.297*sin(a),1.498),.032,BRASS,n=14,steps=9)
    ellipsoid((0,0,1.367),(.178,.178,.174),n=44,steps=23)
    lathe([(1.493,.093),(1.522,.088),(1.553,.049),(1.572,.05)],BRASS,32)
    ellipsoid((0,0,1.605),.065,BRASS,n=28,steps=16)

def king():
    plinth(1.125)
    stem(1.062,.29,1.125,True)
    lathe([(1.078,.164),(1.09,.201),(1.101,.244),(1.113,.252),(1.128,.248),
           (1.142,.222),(1.155,.176),(1.165,.149),(1.185,.147),(1.213,.159),
           (1.246,.181),(1.31,.236),(1.354,.261),(1.387,.268),(1.402,.264),
           (1.413,.261),(1.447,.26),(1.459,.248),(1.463,.219),(1.469,.197),
           (1.494,.163),(1.511,.131),(1.526,.094),(1.534,.05),(1.534,.018)])
    torus(1.179,.15,.013)
    lathe([(1.397,.26),(1.402,.27),(1.41,.272),(1.436,.272),(1.442,.264),(1.446,.246)],BRASS)
    torus(1.46,.232,.0085)
    for k in range(12):
        a=tau*k/12
        ellipsoid((.27*cos(a),.27*sin(a),1.423),.012,LINER,n=8,steps=6)
    lathe([(1.504,.091),(1.52,.114),(1.539,.116),(1.559,.09),(1.573,.055)],BRASS,40)
    # Flared, bevelled cross.
    half=[(.069,1.543),(.032,1.684),(.15,1.654),(.15,1.778),(.032,1.747),(.062,1.868)]
    outline=half+[(-x,z) for x,z in half[::-1]]
    bevel(loft("Cross",[[(x,y,z) for x,z in outline] for y in [.047,-.047]],BRASS),.011,3)
    for side in [-1,1]:
        ellipsoid((0,.045*side,1.717),(.049,.017,.049),LINER)
        ellipsoid((0,.052*side,1.717),(.035,.021,.035),BODY)


def ridge(anchors,mat=BODY,flat=1.0,n=10):
    # Tapered four-point stroke with elliptical sections lying in the XZ plane.
    pts=[anchors[0]]+bezier(*anchors,n=12)
    rings=[]
    for j,(x,y,z,r) in enumerate(pts):
        slope=(Vector(pts[min(j+1,len(pts)-1)][:3])-Vector(pts[max(j-1,0)][:3])).normalized()
        across=slope.cross(Vector((0,1,0))).normalized()
        other=slope.cross(across)
        rings.append([Vector((x,y,z))+r*(cos(k*tau/n)*across+flat*sin(k*tau/n)*other) for k in range(n)])
    return loft("Chisel",rings,mat)

def knight():
    plinth(1.0)
    lathe([(.246,.217),(.275,.253),(.30,.258),(.318,.288),(.334,.294),(.35,.289),(.364,.268),(.368,.14),(.368,.02)])
    torus(.295,.260,.011)
    # Sculpt the arched neck, poll, cheekbones, muzzle and ears in one smooth solid.
    start=len(objects)
    neck_sections=[
        (.33,-.019,.27,.218),(.395,-.03,.273,.206),(.51,-.070,.250,.172),
        (.662,-.12,.212,.142),(.78,-.14,.188,.126),(.88,-.132,.175,.12),
        (1,-.113,.17,.117),(1.1,-.08,.165,.124),(1.17,-.034,.14,.124),
        (1.228,-.015,.121,.099),(1.271,.00,.077,.066),(1.28,.02,.04,.038)]
    neck=loft("Charge",[[(x+rx*cos(j*tau/32),ry*sin(j*tau/32),z) for j in range(32)] for z,x,rx,ry in neck_sections])
    apply(neck,"SUBSURF",levels=2)
    ellipsoid((.077,0,1.097),(.207,.143,.162),rot=.57,n=32,steps=18)
    ellipsoid((.070,0,1.044),(.145,.152,.148),rot=.4)
    ellipsoid((.21,0,1.055),(.209,.111,.106),rot=.81)
    ellipsoid((.304,0,.913),(.099,.099,.095),rot=.74)
    ellipsoid((.224,0,.937),(.166,.089,.068),rot=.57)
    ellipsoid((.259,0,.86),(.091,.089,.055),rot=.67)
    for side in [-1,1]:
        ellipsoid((.052,.079*side,1.023),(.125,.082,.131),rot=-.46)
        ellipsoid((.158,.112*side,1.126),(.081,.04,.052),rot=.31)
        ellipsoid((.32,.067*side,.93),(.061,.042,.054),rot=.1)
        ear=loft("Ear",[[(x+rx*cos(j*tau/14),side*y+ry*sin(j*tau/14),z) for j in range(14)]
                        for z,x,y,rx,ry in [(1.19,.002,.073,.066,.045),(1.27,-.014,.081,.057,.046),
                                            (1.327,-.031,.094,.038,.032),(1.407,-.053,.103,.008,.009)]])
    horse=merge(objects[start:])
    apply(horse,"REMESH",mode="VOXEL",voxel_size=.008,adaptivity=0,use_smooth_shade=True)
    apply(horse,"SMOOTH",iterations=5,factor=.68)
    apply(horse,"DECIMATE",ratio=.132)
    for poly in horse.data.polygons: poly.use_smooth=True
    # A sweep of hand-cut locks, each a separate tapered volume.
    ridge([(-.002,0,1.229,.056),(-.305,0,1.257,.151),(-.391,0,.80,.14),(-.312,0,.421,.02)],flat=.98,n=18)
    for side in [-1,1]:
        s=side
        for x,y,z,dx,dz,r in [
                (-.03,.087,1.233,-.246,-.106,.052),
                (-.094,.103,1.196,-.218,-.18,.063),
                (-.151,.105,1.137,-.207,-.215,.063),
                (-.178,.106,1.058,-.202,-.23,.064),
                (-.20,.109,.981,-.197,-.242,.065),
                (-.223,.11,.884,-.152,-.248,.062),
                (-.229,.111,.796,-.129,-.249,.06),
                (-.219,.12,.695,-.112,-.247,.056)]:
            ridge([(x,y*s,z,r*.42),(x-.12,(y+.04)*s,z+.003,r*1.38),(x+dx*.74,(y+.01)*s,z+dz*.68,r*.83),(x+dx,.066*s,z+dz,.004)],flat=.64)
        # Facial carving, ear insets and the neck tendon.
        ellipsoid((.007,.11*s,1.316),(.012,.012,.062),LINER,rot=-.34)
        ellipsoid((.183,.146*s,1.118),(.031,.013,.019),INK,rot=.28)
        ellipsoid((.191,.156*s,1.119),(.013,.007,.013),BRASS,rot=.35)
        ridge([(.128,.142*s,1.149,.008),(.157,.154*s,1.16,.02),(.199,.148*s,1.158,.016),(.224,.131*s,1.125,.005)])
        ellipsoid((.334,.102*s,.938),(.028,.008,.015),INK,rot=-.69)
        ridge([(.3,.101*s,.928,.005),(.315,.112*s,.962,.009),(.348,.103*s,.978,.009),(.36,.09*s,.943,.005)])
        ridge([(.208,.082*s,.913,.002),(.262,.099*s,.865,.009),(.31,.065*s,.856,.009),(.337,.014*s,.832,.003)],INK)
        ridge([(-.04,.103*s,.987,.015),(-.226,.117*s,.805,.048),(-.07,.18*s,.556,.046),(.057,.167*s,.413,.004)],flat=.46)
        # Brass cheek harness, crossing under the throat and over the nose.
        ridge([(.003,.125*s,1.239,.011),(.074,.163*s,1.138,.014),(.13,.161*s,1.03,.014),(.132,.11*s,.954,.011)],BRASS)
        ridge([(.108,.16*s,1.050,.009),(.188,.139*s,1.057,.012),(.227,.113*s,.981,.012),(.277,.101*s,.961,.009)],BRASS)
        ridge([(.201,.07*s,.907,.007),(.25,.142*s,.931,.015),(.296,.124*s,1.002,.015),(.337,0,1.047,.008)],BRASS)
        ellipsoid((.108,.154*s,1.043),(.041,.014,.041),BRASS)
        ellipsoid((.108,.166*s,1.043),(.028,.009,.028),INK)
        ellipsoid((.108,.172*s,1.043),(.016,.009,.016),BRASS)
    for i in range(-1,2):
        ridge([(-.025,i*.024,1.247,.033),(.051,i*.044,1.322,.074),(.177,i*.047,1.254,.041),(.219,i*.042,1.175+i*.027,.005)])

def bake_model(build):
    build()
    obj=merge(objects[:])
    obj.name=build.__name__.capitalize()
    obj.data.name=obj.name
    obj.data.calc_loop_triangles()
    print(f"Baking {obj.name}: {len(obj.data.loop_triangles)} tris",flush=True)
    bpy.ops.export_scene.gltf(filepath=str(OUT/(build.__name__+".glb")),export_format="GLB",
        use_selection=True,export_animations=False,export_cameras=False,export_lights=False,
        export_texcoords=False,export_yup=True,export_normals=True,export_materials="EXPORT")
    remove(obj)

if __name__ == "__main__":
    targets=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    for build in [pawn,rook,bishop,queen,king,knight]:
        if not targets or build.__name__ in targets:
            bake_model(build)
