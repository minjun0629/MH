"""Generate six original, three-dimensional military chess figurines.
Run blender -b -t 4 --factory-startup --python tools/legion.py.
Local Z is height. The front faces negative Y. Units share a one-tile scale.
"""
import sys
from pathlib import Path
from math import cos, sin, pi, tau
import bpy
from mathutils import Matrix

sys.path.insert(0, str(Path(__file__).parent))
import carve as C
from carve import lathe, ridge, torus, ellipsoid, loft, bevel, BODY, BRASS, INK, LINER

C.OUT = C.OUT.parent / "legion"
C.OUT.mkdir(exist_ok=True)
CLOTH, LIGHT, STEEL = [bpy.data.materials.new(n) for n in ("Velvet","Gem","Plate")]


def slab(label, profile, front, back, surface, bevel_size=.004):
    # An engraved, tapered plate. Winding is outward on the first face.
    obj = loft(label,[[(x,y,z) for x,z in profile] for y in (back,front)],surface)
    return bevel(obj,bevel_size,2)


def jewel(x,y,z,w,h,surf=LIGHT):
    # Oval cabochon with a raised chased border and sculpted laurel sprays.
    h = min(h, w*1.24)
    ellipsoid((x,y,z), (w,.024,h), BRASS, n=28, steps=12)
    ellipsoid((x,y-.013,z), (w*.815,.022,h*.812), INK, n=24, steps=12)
    ellipsoid((x,y-.018,z), (w*.687,.025,h*.669), surf, n=22, steps=12)
    if w>=.06:
        for s in [-1,1]:
            for i in range(4):
                a=.22+i*.33
                xx=x+s*w*(.37+sin(a)*.89)
                zz=z+h*(.76-cos(a)*1.76)
                ellipsoid((xx,y-.002,zz), (w*.149,.010,h*.35),BRASS,rot=s*(.91-a*1.25),n=10,steps=6)


def ringlet(radius):
    lathe([(.086,radius*.984),(.088,radius),(.113,radius),(.119,radius*.955)],CLOTH)
    torus(.106,radius,.006,LIGHT,56,6)
    for k in range(12):
        a=tau*(k+.5)/12
        ellipsoid((radius*.92*cos(a),radius*.92*sin(a),.155),.013,BRASS,n=8,steps=5)


def mantle(top, width, s=1.):
    # Folded and trimmed half-cape. Variable hemline and curled edges.
    def seam(a,h,t):
        r=(width*(1.-h)+width*.76*h+sin(h*pi)*.038)+sin(a*9)*.016*t
        return (r*cos(a),r*sin(a)*.82+.05, .213+h*(top-.213)+.04*cos(5*a)*(1.-h))
    def row(h,t):
        n=54
        outer=[seam(-.21+j*(pi+.42)/n,h,t) for j in range(n+1)]
        return outer+[(x*.94,y*.93,z) for x,y,z in outer[::-1]]
    loft("Drape",[row(h,1.-h*.56) for h in (0,.08,.25,.5,.7,.91,1.)],CLOTH)
    loft("Trim",[row(h,1.1) for h in (.045,.074)],BRASS)


def shoulder(x, z, s, sign):
    def cup(level,r,metal):
        starts=len(C.objects)
        lathe([(level-.02,r*.85),(level,r),(level+.022,r),(level+.027,r*.964),
               (level+.078,r*.86),(level+.103,r*.48),(level+.107,.035)],metal,n=32)
        torus(level+.016,r,.009,BRASS,32,6)
        mat=Matrix.Translation((x,0,z)) @ Matrix.Rotation(.38*sign,4,"Y") @ Matrix.Scale(s,4)
        for p in C.objects[starts:]:
            p.data.transform(mat)
    cup(-.046,.165,STEEL)
    cup(.011,.161,BODY)
    cup(.071,.139,STEEL)
    ellipsoid((x,-.142*s,z+.063*s),.026*s,BRASS,n=10,steps=7)


def helm(z, s=1., royal=False):
    start=len(C.objects)
    # The eye slit and respirator are recessed between overlapping plates.
    lathe([(-.175,.097),(-.146,.14),(-.035,.161),(.055,.161),(.117,.139),
           (.174,.074),(.184,.019)],INK,40)
    lathe([(.028,.164),(.042,.176),(.071,.174),(.112,.15),(.157,.112),(.189,.047),(.195,.014)],BODY,40)
    torus(.035,.17,.012,BRASS,48,7)
    lathe([(-.174,.106),(-.144,.142),(-.07,.169),(-.035,.173),(-.012,.163)],STEEL,n=40)
    torus(-.022,.164,.01,BRASS,48,7)
    lathe([(-.008,.162),(.006,.164),(.012,.162)],LIGHT,40)
    for k in range(-3,4):
        a=k*.26-pi*.5
        ellipsoid((.163*cos(a),.163*sin(a),-.077),(.009,.009,.038),INK,n=8,steps=6)
    slab("Nasal",[(0,-.159),(.021,-.096),(.018,.075),(0,.159),(-.018,.075),(-.021,-.096)],-.187,-.144,BRASS)
    for i in [-1,1]:
        ellipsoid((.164*i,-.02,0),(.021,.039,.047),BRASS,n=10,steps=8)
        ellipsoid((.177*i,-.02,0),(.015,.023,.022),LIGHT,n=8,steps=5)
    if royal:
        torus(.095,.167,.017,BRASS)
        for k in range(8):
            a=tau*k/8
            h=.22 if k%2==0 else .168
            profile=[(-.048,.093),(0,.076),(.048,.093),(.035,.139),(0,h),(-.035,.139)]
            spike=slab("Ray",profile,-.187,-.149,BRASS)
            spike.data.transform(Matrix.Rotation(a,4,"Z"))
            ellipsoid((.185*sin(a),-.185*cos(a),.125),.019,LIGHT,n=9,steps=6)
    for part in C.objects[start:]:
        part.data.transform(Matrix.Translation((0,0,z)) @ Matrix.Scale(s,4))


def pawn():
    C.plinth(.82)
    ringlet(.303)
    lathe([(.26,.154),(.326,.157),(.361,.116),(.443,.131),(.56,.168),(.59,.134),(.63,.059)],BODY)
    torus(.344,.143,.016)
    for i in [-1,1]:
        shoulder(.144*i,.505,.62,i)
    helm(.748,.896)
    # Heater shield, enamel inlay, a brass chevron, and a faceted boss.
    silhouette=[(0,.294),(.116,.397),(.149,.603),(0,.659),(-.149,.603),(-.116,.397)]
    slab("Shield",silhouette,-.229,-.19,BRASS,.012)
    slab("Field",[(x*.863,.496+(z-.496)*.864) for x,z in silhouette],-.238,-.217,CLOTH)
    jewel(0,-.244,.505,.064,.109)
    lathe([(.902,.053),(.946,.047),(.963,.018)],BRASS,22)
    ridge([(0.,.0,.938,.021),(0.,.092,1.152,.066),(.02,.167,1.039,.060),(.05,.247,.962,.003)],CLOTH,n=12)


def knight():
    C.knight()
    ringlet(.369)
    # Chanfron, luminous crest and layered horse barding.
    for side in [-1,1]:
        ridge([(.081,.043*side,1.288,.009),(.204,.091*side,1.231,.028),
               (.240,.103*side,1.137,.023),(.327,.058*side,1.037,.006)],STEEL,n=9)
        ridge([(.017,.107*side,1.226,.014),(.087,.175*side,1.152,.034),
               (.103,.184*side,1.052,.023),(.139,.148*side,.977,.011)],CLOTH,n=9)
        for i in range(4):
            z=.445+i*.097
            y=(.177-.013*i)*side
            x=.075-.041*i
            ridge([(x,y,z,.009),(x-.072,y*1.21,z+.09,.037),
                   (x-.201,y*1.02,z+.034,.043),(x-.306,y*.65,z-.005,.003)],STEEL,n=10)
            ridge([(x,y,z,.006),(x-.072,y*1.32,z+.063,.011),
                   (x-.202,y*1.24,z+.002,.009),(x-.303,y*.65,z-.021,.003)],BRASS,n=8)
        ellipsoid((.106,.182*side,1.046),(.041,.018,.042),BRASS)
        ellipsoid((.106,.192*side,1.046),(.027,.018,.027),LIGHT)
    ridge([(.073,0,1.26,.045),(-.016,0,1.62,.115),(-.239,0,1.618,.183),(-.441,0,1.226,.008)],CLOTH,flat=.61,n=16)
    for i in range(5):
        d=.022*i
        ridge([(.048,0,1.334,.021),(-.087,0,1.52+d,.109),(-.312-d,0,1.478+d,.101),(-.423-d,0,1.221-d,.002)],CLOTH,flat=.71,n=14)
    ridge([(.089,0,1.283,.015),(.21,0,1.248,.031),(.269,0,1.127,.021),(.342,0,1.022,.013)],BRASS)
    ellipsoid((.269,0,1.161),(.034,.037,.058),LIGHT,rot=-.61)


def rook():
    C.rook()
    ringlet(.372)
    for i in range(8):
        a=i*tau/8
        mat=Matrix.Rotation(a,4,"Z")
        for surface,prof,y in [(BRASS,[(-.055,.337),(.055,.337),(.031,.659),(0,.72),(-.031,.659)],-.216),
                               (CLOTH,[(-.038,.352),(.038,.352),(.021,.644),(0,.689),(-.021,.644)],-.219),
                               (LIGHT,[(-.01,.467),(.01,.467),(.011,.629),(0,.652),(-.011,.629)],-.225)]:
            slab("Lancet",prof,y,-.169,surface,.002).data.transform(mat)
    lathe([(.966,.084),(1.029,.106),(1.22,.004)],LIGHT,n=6)
    torus(1.016,.127,.011,BRASS,32,7)


def bishop():
    C.bishop()
    ringlet(.36)
    mantle(.792,.303)
    torus(.939,.14,.016,CLOTH)
    jewel(0,-.211,1.068,.056,.097)
    for side in [-1,1]:
        shoulder(.175*side,.715,.66,side)
    # Crozier curling around an inset stone.
    x,y=.306,-.113
    p=lathe([(.196,.025),(.226,.028),(.252,.016),(1.02,.014),(1.132,.026)],BRASS,n=14)
    p.data.transform(Matrix.Translation((x,y,0)))
    obj=torus(0,.084,.015,BRASS,32,7)
    obj.data.transform(Matrix.Translation((x,y,1.195)) @ Matrix.Rotation(pi*.5,4,"X"))
    ellipsoid((x,y,1.195),.043,LIGHT,n=13,steps=8)
    jewel(0,-.166,.671,.045,.085)


def queen():
    C.queen()
    ringlet(.394)
    mantle(.927,.332)
    for s in [-1,1]:
        for k in range(4):
            x=.219+.035*k
            end=.94+.082*k
            ridge([(.115*s,0,.723,.012),(.175*s,0,.922,.081),((x+.09)*s,0,.81,.089),
                   ((x+.089)*s,0,end,.004)],STEEL if k%2==0 else BRASS,flat=.76,n=12)
        shoulder(.193*s,.841,.72,s)
    for k in range(10):
        a=tau*k/10
        ellipsoid((.208*cos(a),.208*sin(a),1.297),.023,LIGHT,n=9,steps=6)
    jewel(0,-.196,.829,.075,.144)
    ellipsoid((0,0,1.616),.067,LIGHT,n=22,steps=12)


def king():
    C.plinth(1.125)
    ringlet(.417)
    lathe([(.24,.244),(.356,.256),(.435,.199),(.52,.173),(.59,.189),(.83,.24),(.968,.27),
           (1.01,.224),(1.087,.143),(1.112,.068)],BODY)
    mantle(1.,.352)
    for h,r,t in [( .513,.179,.016),(.573,.187,.022),(.608,.188,.011),(1.06,.19,.024)]:
        torus(h,r,t)
    for s in [-1,1]:
        shoulder(.267*s,.918,1.01,s)
        ridge([(.279*s,-.073,.991,.051),(.365*s,-.084,.764,.082),(.329*s,-.166,.659,.073),
               (.226*s,-.171,.519,.017)],BODY,n=16)
        ridge([(.272*s,-.127,1.,.012),(.236*s,-.196,.91,.043),(.165*s,-.228,.871,.034),
               (0,-.254,.811,.021)],BRASS,n=11)
    helm(1.284,1.24,True)
    jewel(0,-.268,.838,.087,.137)
    # Cross finial and long blade down the cuirass.
    cross=[(-.027,1.482),(.027,1.482),(.023,1.683),(.116,1.65),(.116,1.753),
           (.023,1.73),(.046,1.843),(-.046,1.843),(-.023,1.73),(-.116,1.753),
           (-.116,1.65),(-.023,1.683)]
    slab("Finial",cross,-.038,.038,BRASS,.008)
    jewel(0,-.043,1.702,.047,.061)
    slab("Blade",[(0,.221),(.034,.298),(.03,.602),(-.03,.602),(-.034,.298)],-.26,-.226,STEEL)
    slab("Guard",[(-.152,.548),(0,.58),(.152,.548),(.122,.601),(0,.63),(-.122,.601)],-.276,-.21,BRASS)
    jewel(0,-.277,.591,.05,.052)
    for i in [-1,1]:
        ellipsoid((i*.172,-.203,.591),(.064,.068,.077),STEEL,n=14,steps=8)


targets = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
for build in [pawn,rook,knight,bishop,queen,king]:
    if not targets or build.__name__ in targets:
        C.bake_model(build)
