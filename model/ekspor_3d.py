# Skrip Blender (bpy) untuk model laptop. Pakai: python ekspor_3d.py <skala> <sampel> <keluaran>
import bpy,math,random,sys,json,numpy as np
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view
SC=float(sys.argv[1]);SPP=int(sys.argv[2]);OUT=sys.argv[3]
bpy.ops.wm.read_factory_settings(use_empty=True);S=bpy.context.scene;random.seed(4)
def mat(n,c,m=0,r=.5,coat=0,bump=None,em=None):
    x=bpy.data.materials.new(n);x.use_nodes=True;t=x.node_tree;p=t.nodes['Principled BSDF']
    p.inputs['Base Color'].default_value=(*c,1);p.inputs['Metallic'].default_value=m;p.inputs['Roughness'].default_value=r;p.inputs['Coat Weight'].default_value=coat;p.inputs['Coat Roughness'].default_value=.08
    if bump:
        N=t.nodes.new('ShaderNodeTexNoise');N.inputs['Scale'].default_value=bump[0];N.inputs['Detail'].default_value=3;B=t.nodes.new('ShaderNodeBump');B.inputs['Strength'].default_value=bump[1];B.inputs['Distance'].default_value=.02
        C=t.nodes.new('ShaderNodeTexCoord');t.links.new(C.outputs['Object'],N.inputs['Vector']);t.links.new(N.outputs['Fac'],B.inputs['Height']);t.links.new(B.outputs['Normal'],p.inputs['Normal'])
    return x
ALU=mat('alu',(.70,.71,.735),1,.34,bump=(60,.04));ALUD=mat('alud',(.33,.34,.36),1,.42,bump=(40,.05));PCB=mat('pcb',(.012,.022,.034),0,.38,.35)
CELL=mat('cell',(.012,.0125,.015),0,.42,.15,bump=(1.3,.35));TAPE=mat('tape',(.006,.006,.007),0,.55);COP=mat('cop',(.86,.42,.25),1,.24,bump=(9,.08));NI=mat('ni',(.74,.73,.71),1,.22);GOLD=mat('gold',(.9,.62,.25),1,.25)
CHIP=mat('chip',(.014,.014,.016),0,.36);FAN=mat('fan',(.02,.021,.024),0,.33,.2);STK=mat('stk',(.74,.75,.77),0,.5);GREY=mat('grey',(.16,.17,.19),0,.5);CAP=mat('cap',(.36,.26,.17),0,.4);GLASS=mat('glass',(.004,.004,.005),0,.05,1);BLK=mat('blk',(.004,.004,.004),0,.5);INK=mat('ink',(.55,.56,.58),0,.5);RAMP=mat('ram',(.01,.05,.035),0,.36,.35)
root=None
def fin(o,m,bev=0,seg=3,par=None,smooth=True):
    if m:o.data.materials.append(m)
    if bev:
        b=o.modifiers.new('b','BEVEL');b.width=bev;b.segments=seg;b.limit_method='ANGLE';b.angle_limit=math.radians(40)
        w=o.modifiers.new('w','WEIGHTED_NORMAL');w.keep_sharp=False
    if smooth and hasattr(o.data,'polygons'):
        for p in o.data.polygons:p.use_smooth=bool(bev) or len(p.vertices)==4 and smooth=='all'
    if par:o.parent=par
    return o
def mesh(n,v,f):
    d=bpy.data.meshes.new(n);d.from_pydata(v,[],f);d.update();o=bpy.data.objects.new(n,d);S.collection.objects.link(o);return o
def box(x,y,z,w,d,h,m,bev=.03,par=None,rot=0):  # z = alas
    v=[(a*w/2,b*d/2,c*h) for c in(0,1) for a,b in((-1,-1),(1,-1),(1,1),(-1,1))]
    o=mesh('b',v,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]);o.location=(x,y,z);o.rotation_euler[2]=rot;return fin(o,m,min(bev,w/3,d/3,h/2.2),3,par)
def rr(w,d,r,n=14):
    p=[]
    for cx,cy,a in((w/2-r,d/2-r,0),(-w/2+r,d/2-r,90),(-w/2+r,-d/2+r,180),(w/2-r,-d/2+r,270)):
        for i in range(n+1):t=math.radians(a+90*i/n);p.append((cx+r*math.cos(t),cy+r*math.sin(t)))
    return p
def slab(w,d,r,z,h,m,bev,par=None,loc=(0,0,0)):
    p=rr(w,d,r);n=len(p);o=mesh('s',[(x,y,z) for x,y in p]+[(x,y,z+h) for x,y in p],[tuple(range(n))[::-1],tuple(range(n,2*n))]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)])
    o.location=loc;return fin(o,m,bev,4,par)
def ring(w,d,r,t,z,h,m,bev):
    a=rr(w,d,r);b=rr(w-2*t,d-2*t,max(.1,r-t));n=len(a);v=[(x,y,k) for k in(z,z+h) for q in(a,b) for x,y in q];f=[]
    for i in range(n):
        j=(i+1)%n;f+=[(i,j,2*n+j,2*n+i),(n+j,n+i,3*n+i,3*n+j),(2*n+i,2*n+j,3*n+j,3*n+i),(j,i,n+i,n+j)]
    return fin(mesh('r',v,f),m,bev,3)
def cyl(x,y,z,r,h,m,bev=.02,seg=48,par=None):
    p=[(r*math.cos(2*math.pi*i/seg),r*math.sin(2*math.pi*i/seg)) for i in range(seg)];n=seg
    o=mesh('c',[(a,b,0) for a,b in p]+[(a,b,h) for a,b in p],[tuple(range(n))[::-1],tuple(range(n,2*n))]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]);o.location=(x,y,z);return fin(o,m,bev,2,par)
def tube(pts,r,m,flat=1,res=16):
    c=bpy.data.curves.new('t','CURVE');c.dimensions='3D';c.bevel_depth=r;c.bevel_resolution=6;s=c.splines.new('BEZIER');s.bezier_points.add(len(pts)-1)
    for b,p in zip(s.bezier_points,pts):b.co=p;b.handle_left_type=b.handle_right_type='AUTO'
    s.resolution_u=res;o=bpy.data.objects.new('t',c);S.collection.objects.link(o);c.materials.append(m);return o
def text(t,x,y,z,s,m,rot=0,par=None):
    c=bpy.data.curves.new('x','FONT');c.body=t;c.size=s;c.align_x='CENTER';c.align_y='CENTER';c.extrude=.001;o=bpy.data.objects.new('x',c);S.collection.objects.link(o);o.location=(x,y,z);o.rotation_euler[2]=rot;c.materials.append(m);return o
def screw(x,y,z,r=.2):
    cyl(x,y,z,r*1.7,.04,GOLD);cyl(x,y,z+.03,r,.09,NI,.03);
    for a in(0,math.pi/2):box(x,y,z+.1,r*1.2,.05,.03,BLK,0,rot=a+.4)
# ---- badan
W,D=32,22.5
slab(W,D,1.5,0,.25,ALU,.1);ring(W,D,1.5,.42,.1,1.15,ALU,.09);slab(W-.9,D-.9,1.1,.2,.08,ALUD,0)
for y in(6.8,4.9,3.0):  # port sisi kanan
    o=box(W/2-.03,y,.5,.12,1.0 if y!=3 else 1.5,.36,BLK,.05)
F=.28
# ---- baterai
for i,(x,w) in enumerate(((-10,9.2),(0,10.2),(10,9.2))):
    box(x,-6.9,F,w,6.6,.62,CELL,.28)
    box(x,-3.75,F+.2,w-.5,.35,.46,TAPE,.05)
box(0,-3.25,F,28.6,.9,.42,PCB,.04)
box(0,-6.9,F+.625,5.4,3,.012,STK,0);text('LI-ION BATTERY',0,-6.1,F+.64,.52,BLK)
for i in range(5):box(-.9+random.uniform(-.1,.1),-6.75-i*.26,F+.638,random.uniform(2,3.2),.07,.003,GREY,0)
box(1.8,-7.3,F+.638,.95,.95,.003,GREY,0)
for x in(-10,10):box(x,-9.2,F+.625,5,.5,.01,GREY,0)
for x in(-14.9,-5.1,5.1,14.9):screw(x,-3.25,F+.4,.17)
# ---- papan utama
box(0,4.0,F,14.6,12.6,.16,PCB,.03);box(-10.5,-.9,F,8,2.9,.16,PCB,.03);box(10.5,-.9,F,8,2.9,.16,PCB,.03)
T=F+.16
# ---- kipas
for sx in(-1,1):
    cx,cy=sx*11.2,5.0
    slab(7.9,8.1,1.2,F,.2,ALUD,.03,loc=(cx,cy,0))
    a=[(3.45*math.cos(2*math.pi*i/72),3.45*math.sin(2*math.pi*i/72)) for i in range(72)];b=[(3.75*x/3.45,3.75*y/3.45) for x,y in a]
    v=[(x,y,z) for z in(.2,.78) for q in(b,a) for x,y in q];n=72;f=[]
    for i in range(n):
        j=(i+1)%n;f+=[(i,j,2*n+j,2*n+i),(n+j,n+i,3*n+i,3*n+j),(2*n+i,2*n+j,3*n+j,3*n+i)]
    o=mesh('h',v,f);o.location=(cx,cy,F);fin(o,ALUD,.03)
    cyl(cx,cy,F+.2,1.35,.5,FAN,.1);cyl(cx,cy,F+.7,.85,.015,STK,0)
    vv=[];ff=[]
    for k in range(47):
        t0=2*math.pi*k/47;base=len(vv)
        for s in range(7):
            u=s/6;r=1.3+2.0*u;t=t0+sx*(.42*u*u);
            for z,dt in((.24,0),(.68,.035)):vv.append((r*math.cos(t+dt),r*math.sin(t+dt),z))
        for s in range(6):q=base+2*s;ff.append((q,q+2,q+3,q+1))
    o=mesh('bl',vv,ff);o.location=(cx,cy,F);fin(o,FAN);m=o.modifiers.new('s','SOLIDIFY');m.thickness=.035
    for i in range(44):box(cx-3.3+i*.153,9.75,F+.1,.045,1.1,.75,COP if 0 else NI,0)
    box(cx,9.75,F+.84,7,1.2,.05,ALUD,.02)
    for dx,dy in((-3.5,-3.6),(3.5,-3.6)):screw(cx+dx,cy+dy,F+.2,.15)
# ---- prosesor + pipa tembaga
CX,CY=-2.6,5.6
box(CX,CY,T,4.3,4.0,.12,NI,.05);box(CX,CY,T+.1,3.1,3.0,.26,COP,.06)
for dx in(-1.85,1.85):
    for dy in(-1.7,1.7):cyl(CX+dx,CY+dy,T+.1,.26,.2,NI,.03);cyl(CX+dx,CY+dy,T+.3,.17,.1,ALUD,.03)
z=T+.5
for k in(0,1):
    o=tube([(-14.4,9.4+k*.62,z),(-9,9.4+k*.62,z),(-5.6,8.2+k*.5,z),(CX,5.2+k*.85,z),(2.2,7.7+k*.55,z),(8,9.4+k*.62,z),(14.4,9.4+k*.62,z)],.3,COP);o.scale[2]=.62;o.location[2]=z*(1-.62)
box(3.9,8.0,T,2.3,1.9,.14,NI,.04)
# ---- RAM
RX,RY=3.75,2.1
for k in(0,1):
    y=RY+k*3.0-.9;box(RX,y-1.35,T,7,.5,.42,BLK,.05);box(RX,y,T+.2,6.7,2.5,.1,RAMP,.02)
    for i in range(4):box(RX-2.45+i*1.63,y+.1,T+.3,1.2,1.55,.1,CHIP,.02)
    box(RX,y+.1,T+.402,3.5,.8,.006,STK,0)
    for i in range(3):box(RX-.6,y+.3-i*.17,T+.41,random.uniform(1.3,2),.05,.002,GREY,0)
    for s in(-1,1):box(RX+s*3.5,y-.2,T,.14,2.3,.45,NI,.03)
# ---- SSD
SX,SY=-3.2,-.55
box(SX+4.2,SY,T,.6,2.3,.4,BLK,.04);box(SX,SY,T+.14,8,2.2,.09,PCB,.02)
for dx,w in((-2.4,1.9),(-.2,1.9),(1.7,1.2),(3.0,.8)):box(SX+dx,SY,T+.23,w,1.5 if w>1 else .9,.12,CHIP,.02)
box(SX-1.1,SY,T+.352,4.2,1.35,.006,STK,0);text('SSD',SX-2.4,SY+.05,T+.362,.75,BLK)
for i in range(4):box(SX-.3,SY+.36-i*.22,T+.36,random.uniform(1.3,1.9),.06,.002,GREY,0)
screw(SX-4.15,SY,T+.18,.16)
# ---- komponen kecil
taken=[(CX,CY,5.6,5.2),(RX,3.3,8.2,6.6),(SX,SY,9.9,2.8),(3.9,8,2.6,2.2)]
def free(x,y,w,d):
    if any(abs(x-a)<(w+c)/2 and abs(y-b)<(d+e)/2 for a,b,c,e in taken):return False
    ok=(abs(x)<7.1-w/2 and -2.1+d/2<y<8.6) or (7<abs(x)<14.2-w/2 and -2.2+d/2<y<.4-d/2);return ok
K=[((1.3,1.3,.12),CHIP,12),((.8,.8,.34),GREY,16),((.7,.5,.1),CHIP,36),((.34,.2,.13),CAP,150),((.2,.12,.09),CAP,260),((.22,.13,.05),CHIP,160),((.5,.5,.2),NI,10)]
for (w,d,h),m,n in K:
    for _ in range(n):
        for _ in range(14):
            x,y=random.uniform(-14.2,14.2),random.uniform(-2.2,8.6)
            if random.random()<.5:w,d=d,w
            if free(x,y,w+.08,d+.08):box(x,y,T,w,d,h,m,.02);taken.append((x,y,w,d));break
for x,y in((-6.8,7.9),(6.8,-1.7),(-6.7,2.3),(-14,-1.9),(14,-1.9),(6.9,8.0)):screw(x,y,T,.18)
# ---- kabel
for x,w in((-7.7,1.5),(8.6,2.1)):
    pts=[(-1.9,T+.12),(-2.3,T+.42),(-2.8,T+.44),(-3.2,F+.5)];v=[(x+s*w/2,y,zz) for y,zz in pts for s in(-1,1)];o=mesh('f',v,[(2*i,2*i+1,2*i+3,2*i+2) for i in range(3)]);fin(o,TAPE);m=o.modifiers.new('u','SUBSURF');m.render_levels=3;m=o.modifiers.new('s','SOLIDIFY');m.thickness=.03;box(x,-1.8,T,w+.3,.4,.22,BLK,.03)
for k,c in((0,BLK),(1,STK)):tube([(-6.4,.9+k*.3,T+.2),(-7.15,2.5+k*.2,T+.25),(-7.1+k*.14,6,T+.25),(-7.0+k*.14,10.6,T+.3)],.055,c)
# ---- layar
hinge=bpy.data.objects.new('hinge',None);S.collection.objects.link(hinge);hinge.location=(0,D/2-.25,1.15);hinge.rotation_euler[0]=math.radians(74)
for x in(-9.5,9.5):
    o=cyl(0,0,0,.42,6,ALUD,.05);o.rotation_euler=(0,math.pi/2,0);o.location=(x-3,D/2-.3,1.05)
LH=21.6;par=hinge
slab(W,LH,1.5,-.42,.42,ALU,.1,par,(0,LH/2+.2,0));  # sisi dalam = +z lokal setelah dibuka
slab(W-.5,LH-.5,1.3,0,.03,GLASS,.01,par,(0,LH/2+.2,0))
iw,ih=640,410;yy,xx=np.mgrid[0:1:ih*1j,0:1:iw*1j];img=np.ones((ih,iw,4),np.float32)
base=np.array([.80,.86,.93]);col=np.ones((ih,iw,3))*base
for (cx_,cy_,sx_,sy_,c) in((.12,.2,.36,.5,(.36,.72,.60)),(.55,.05,.38,.42,(.98,.62,.34)),(.95,.35,.32,.55,(.96,.52,.60)),(.7,.95,.4,.4,(.48,.52,.96)),(.2,.95,.35,.35,(.70,.86,.98))):
    g=np.exp(-(((xx-cx_)/sx_)**2+((yy-cy_)/sy_)**2)*2)[...,None];col=col*(1-g*1.0)+np.array(c)*g
for k in range(9):  # lembaran halus
    w=.5+.05*k+.16*np.sin(xx*3.1+k*.32)+.05*np.sin(xx*7+k*.2);d=yy-w;s=np.where(d<0,np.exp(d*22),0)[...,None];col=col*(1-s*.16)+s*.16*(1 if k%2 else .55)
img[...,:3]=np.clip(col,0,1);I=bpy.data.images.new('wp',iw,ih);I.pixels.foreach_set(img.ravel())
sw,sh=W-1.5,LH-2.0;o=mesh('scr',[(-sw/2,-sh/2,0),(sw/2,-sh/2,0),(sw/2,sh/2,0),(-sw/2,sh/2,0)],[(0,1,2,3)]);uv=o.data.uv_layers.new()
for i,c in enumerate(((0,0),(1,0),(1,1),(0,1))):uv.data[i].uv=c
o.parent=hinge;o.location=(0,LH/2+.3,.034)
m=mat('scr',(0,0,0),0,.12,1);t=m.node_tree;ti=t.nodes.new('ShaderNodeTexImage');ti.image=I;t.links.new(ti.outputs[0],t.nodes['Principled BSDF'].inputs['Emission Color']);t.nodes['Principled BSDF'].inputs['Emission Strength'].default_value=.95;o.data.materials.append(m)
o=cyl(0,LH-.3,.035,.1,.01,CHIP,0,24,hinge)

import time
bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get()
scr=[o for o in S.objects if o.name.startswith('scr')][0]
obs=[o for o in S.objects if o.type in('MESH','CURVE','FONT') and o is not scr];new=[]
for o in obs:
    me=bpy.data.meshes.new_from_object(o.evaluated_get(dg),preserve_all_data_layers=False,depsgraph=dg);me.transform(o.matrix_world)
    n=bpy.data.objects.new('m',me);new.append(n)
me=bpy.data.meshes.new_from_object(scr.evaluated_get(dg),preserve_all_data_layers=True,depsgraph=dg);me.transform(scr.matrix_world);ns=bpy.data.objects.new('layar',me)
for o in list(S.objects):bpy.data.objects.remove(o)
for n in new+[ns]:S.collection.objects.link(n)
for n in new:n.select_set(True)
bpy.context.view_layer.objects.active=new[0];bpy.ops.object.join();B=bpy.context.object;B.name='badan'
print('verts',len(B.data.vertices),'faces',len(B.data.polygons),[m.name for m in B.data.materials]);t=time.time()
while B.data.uv_layers:B.data.uv_layers.remove(B.data.uv_layers[0])
B.data.uv_layers.new(name='UVMap')
bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(70),island_margin=.0004,scale_to_bounds=False);bpy.ops.object.mode_set(mode='OBJECT');print('uv',time.time()-t)
im=bpy.data.images.new('ao',4096,4096)
for m in B.data.materials:
    n=m.node_tree.nodes.new('ShaderNodeTexImage');n.image=im;m.node_tree.nodes.active=n
S.render.engine='CYCLES';S.cycles.samples=24;S.world=S.world or bpy.data.worlds.new('w');S.world.light_settings.distance=9
S.render.bake.margin=3;bpy.ops.object.bake(type='AO');print('ao',time.time()-t)
im.filepath_raw=OUT+'.png';im.file_format='PNG';im.save()
for m in B.data.materials:
    nt=m.node_tree
    for n in [n for n in nt.nodes if n.type in('TEX_IMAGE','BUMP','TEX_NOISE','TEX_COORD')]:nt.nodes.remove(n)
bpy.ops.export_scene.gltf(filepath=OUT+'.glb',export_format='GLB',export_yup=True,export_apply=False,export_animations=False,export_image_format='NONE')
