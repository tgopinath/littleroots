"""Renders every LittleRoots object from code. Original geometry; the wooden figures use
glyph outlines from Noto Emoji (SIL OFL 1.1). No stock or AI-generated pictures are used.
  Blender -b --factory-startup -P tool/assets/render_objects.py -- OUT_DIR FONT.ttf [part/parts] [only,names]"""
import bpy, json, math, os, sys, random
from mathutils import Vector, noise
A = sys.argv[sys.argv.index('--') + 1:]
OUT, FONT = A[0], A[1]   # FONT.ttf needs FONT.json beside it (silhouettes.py)
PART, PARTS = map(int, A[2].split('/')) if len(A) > 2 else (0, 1)
THREADS = max(2, (os.cpu_count() - 2) // PARTS)
ONLY = set(A[3].split(',')) if len(A) > 3 else None
HERE = os.path.dirname(os.path.abspath(__file__))
S = bpy.context.scene

def lin(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c) + (1,)

def setup():
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    S.render.engine = 'CYCLES'; S.cycles.samples = 40; S.cycles.use_denoising = True
    S.render.film_transparent = True
    S.render.resolution_x = S.render.resolution_y = 384
    S.render.image_settings.file_format = 'PNG'; S.render.image_settings.color_mode = 'RGBA'
    S.view_settings.view_transform = 'Standard'
    S.render.use_persistent_data = True
    S.cycles.device = 'CPU'; S.render.threads_mode = 'FIXED'; S.render.threads = THREADS
    w = bpy.data.worlds.new('w'); S.world = w; w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (1, .97, .92, 1)
    w.node_tree.nodes['Background'].inputs[1].default_value = .55
    def area(loc, e, size, col):
        l = bpy.data.lights.new('l', 'AREA'); l.energy = e; l.size = size; l.color = col
        o = bpy.data.objects.new('l', l); o.location = loc; S.collection.objects.link(o)
        o.rotation_euler = (-Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    area((-3, -3.5, 5), 260, 3, (1, .95, .86)); area((4, -3, 2), 70, 4, (.9, .95, 1)); area((0, 4, 4), 90, 3, (1, 1, 1))
    c = bpy.data.cameras.new('c'); c.type = 'ORTHO'
    cam = bpy.data.objects.new('c', c); S.collection.objects.link(cam); S.camera = cam
    d = Vector((0, -math.cos(math.radians(24)), math.sin(math.radians(24))))
    cam.location = d * 12; cam.rotation_euler = (-cam.location).to_track_quat('-Z', 'Y').to_euler()
    return cam

def mat(col, rough=.45, col2=None, scale=3., mix=.5, bump=0., stretch=(1, 1, 1), sss=0., coat=0., metal=0., alpha=1., trans=0.):
    m = bpy.data.materials.new('m'); m.use_nodes = True; n = m.node_tree; b = n.nodes['Principled BSDF']
    b.inputs['Roughness'].default_value = rough; b.inputs['Coat Weight'].default_value = coat
    b.inputs['Metallic'].default_value = metal; b.inputs['Subsurface Weight'].default_value = sss
    b.inputs['Subsurface Radius'].default_value = (.12, .06, .03); b.inputs['Transmission Weight'].default_value = trans
    b.inputs['Alpha'].default_value = alpha
    if col2 or bump:
        t = n.nodes.new('ShaderNodeTexCoord'); mp = n.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = stretch
        nz = n.nodes.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value = scale; nz.inputs['Detail'].default_value = 6
        n.links.new(t.outputs['Object'], mp.inputs[0]); n.links.new(mp.outputs[0], nz.inputs['Vector'])
        if bump:
            bp = n.nodes.new('ShaderNodeBump'); bp.inputs['Strength'].default_value = bump
            n.links.new(nz.outputs[0], bp.inputs['Height']); n.links.new(bp.outputs[0], b.inputs['Normal'])
        if col2:
            r = n.nodes.new('ShaderNodeValToRGB'); r.color_ramp.elements[0].position = .5 - mix / 2; r.color_ramp.elements[1].position = .5 + mix / 2
            r.color_ramp.elements[0].color = lin(col); r.color_ramp.elements[1].color = lin(col2)
            n.links.new(nz.outputs[0], r.inputs[0]); n.links.new(r.outputs[0], b.inputs['Base Color'])
            return m
    b.inputs['Base Color'].default_value = lin(col)
    return m

def wood(c, c2=None):
    r = [int(c[i:i + 2], 16) for i in (0, 2, 4)]
    d = c2 or ''.join('%02X' % int(x * .86) for x in r)
    return mat(d, .5, c, 2.2, .5, .06, (1, 9, 1), coat=.12)

def add(me, m, name='o'):
    o = bpy.data.objects.new(name, me); S.collection.objects.link(o)
    if m: o.data.materials.append(m)
    return o

def smooth(o, sub=0):
    for p in o.data.polygons: p.use_smooth = True
    if sub: o.modifiers.new('s', 'SUBSURF').render_levels = sub
    return o

def lathe(prof, m, seg=72, wob=0., lobes=0, lobe=0., solid=0., bend=0., seed=0):
    vs, fs = [], []; n = len(prof)
    for i in range(seg):
        a = 2 * math.pi * i / seg
        for r, z in prof:
            k = 1 + (lobe * math.cos(lobes * a) if lobes else 0)
            v = Vector((r * k * math.cos(a), r * k * math.sin(a), z))
            if wob: v += v.normalized() * noise.noise(v * 1.6 + Vector((seed, 0, 0))) * wob
            if bend: v.x += bend * (z * z)
            vs.append(v)
    for i in range(seg):
        for j in range(n - 1):
            a, b = i * n + j, ((i + 1) % seg) * n + j
            fs.append((a, b, b + 1, a + 1))
    me = bpy.data.meshes.new('l'); me.from_pydata(vs, [], fs); me.validate(); o = smooth(add(me, m))
    if solid: x = o.modifiers.new('t', 'SOLIDIFY'); x.thickness = solid; x.offset = 1
    return o

def curve(pts, n=24):
    out = []
    P = [pts[0]] + list(pts) + [pts[-1]]
    per = max(2, n // (len(pts) - 1))
    for i in range(1, len(P) - 2):
        for k in range(per):
            t = k / per; p0, p1, p2, p3 = P[i - 1], P[i], P[i + 1], P[i + 2]
            out.append(tuple(.5 * (2 * p1[c] + (p2[c] - p0[c]) * t + (2 * p0[c] - 5 * p1[c] + 4 * p2[c] - p3[c]) * t * t + (3 * p1[c] - p0[c] - 3 * p2[c] + p3[c]) * t ** 3) for c in range(len(p1))))
    return out + [tuple(pts[-1])]

def ball(r, m, loc=(0, 0, 0), sc=(1, 1, 1), wob=0., seed=0):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=28, radius=r, location=loc); o = bpy.context.object
    if wob:
        for v in o.data.vertices: v.co += v.co.normalized() * noise.noise(v.co * 1.8 / r * .6 + Vector((seed, seed, 0))) * wob
    o.scale = sc; o.data.materials.append(m); return smooth(o)

def tube(pts, r, m, taper=None):
    c = bpy.data.curves.new('t', 'CURVE'); c.dimensions = '3D'; c.bevel_depth = r; c.bevel_resolution = 6; c.use_fill_caps = True
    s = c.splines.new('POLY'); s.points.add(len(pts) - 1)
    for i, p in enumerate(pts):
        s.points[i].co = (*p, 1); s.points[i].radius = taper(i / (len(pts) - 1)) if taper else 1
    s.use_smooth = True
    return add(c, m)

def leaf(m, L=.5, W=.2, loc=(0, 0, 0), rot=(0, 0, 0)):
    vs, fs = [], []; n = 14
    for i in range(n + 1):
        t = i / n; w = W * math.sin(math.pi * t ** .8) ** .9
        for s in (-1, -.5, 0, .5, 1): vs.append((s * w, t * L, .25 * w * abs(s) + .25 * L * t * (1 - t)))
    for i in range(n):
        for j in range(4): a = i * 5 + j; fs.append((a, a + 1, a + 6, a + 5))
    me = bpy.data.meshes.new('f'); me.from_pydata(vs, [], fs); o = smooth(add(me, m), 1); o.location = loc; o.rotation_euler = rot
    x = o.modifiers.new('t', 'SOLIDIFY'); x.thickness = .012
    return o

def cube(sz, m, loc=(0, 0, 0), bev=.03, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot); o = bpy.context.object; o.scale = sz
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    b = o.modifiers.new('b', 'BEVEL'); b.width = bev; b.segments = 4; o.data.materials.append(m); return smooth(o)

STEM = lambda: mat('6B4A2B', .8, '4E3520', 8, .5, .3)
GREEN = lambda c='5E8C3E', d='4A7431': mat(c, .5, d, 6, .5, .1)
APPLE = [(0, -.72), (.22, -.8), (.55, -.68), (.84, -.2), (.9, .2), (.72, .6), (.38, .72), (.14, .6), (.0, .44)]

def fruit_apple(c='B8242A', d='D9563A'):
    lathe(curve(APPLE, 40), mat(c, .3, d, 2, .7, stretch=(3, 3, .5), sss=.15, coat=.35), wob=.05, lobes=5, lobe=.018)
    tube([(0, 0, .5), (.03, 0, .75), (.1, 0, .95)], .03, STEM()); leaf(GREEN(), .5, .17, (.06, 0, .8), (.3, .2, -1.1))
def fruit_orange(): ball(.85, mat('E8861E', .45, 'EF9A2E', 60, .4, .22, sss=.2, coat=.15), wob=.03); ball(.07, GREEN('6E7F3A'), (0, -.12, .84), (1, 1, .4))
def fruit_lemon(): o = lathe(curve([(0, -1.02), (.1, -.96), (.24, -.8), (.58, -.42), (.68, 0), (.58, .42), (.22, .82), (.08, .94), (0, .98)], 40), mat('EBCB34', .4, 'F2DA55', 40, .5, .2, sss=.2, coat=.2)); o.rotation_euler = (0, 1.25, .3)
def fruit_pear():
    lathe(curve([(0, -.85), (.3, -.88), (.68, -.6), (.74, -.2), (.52, .25), (.33, .6), (.2, .85), (0, .9)], 40), mat('A9B84A', .4, 'C9C661', 3, .7, .05, sss=.15, coat=.2), wob=.05)
    tube([(0, 0, .85), (.03, 0, 1), (.09, 0, 1.15)], .03, STEM())
def fruit_banana():
    m = mat('E9C63B', .45, 'F0D55A', 3, .6, .04, sss=.15)
    for k in range(3):
        pts = [(math.sin(t) * 1.05, -.12 * k + .1, -math.cos(t) * 1.05 + .35 + k * .1) for t in [(-1.15 + 2.3 * i / 24) for i in range(25)]]
        tube(pts, .23, m, lambda t: max(.18, min(1, math.sin(math.pi * min(1, max(0, t * .94 + .03))) ** .45)))
        tube([pts[-1], (pts[-1][0] + .1, pts[-1][1], pts[-1][2] + .16)], .06, STEM())
        ball(.05, mat('4A3A22'), pts[0])
def fruit_mango(): o = lathe(curve([(0, -.95), (.32, -.86), (.66, -.45), (.72, .05), (.55, .5), (.28, .8), (0, .88)], 40), mat('E9A52C', .35, 'D9622E', 1.1, .8, .03, sss=.2, coat=.25), bend=.18, wob=.05); o.rotation_euler = (0, .6, 0); tube([(.52, 0, .74), (.66, 0, .94)], .035, STEM())
def fruit_grapes():
    m = mat('5B2E63', .25, '74407A', 3, .6, sss=.3, coat=.3); random.seed(4)
    for row, n in enumerate([5, 6, 5, 4, 3, 1]):
        for i in range(n):
            a = 2 * math.pi * i / n + row; r = .13 * n * (.7 if n > 1 else 0)
            ball(.24, m, (r * math.cos(a), r * math.sin(a), .5 - row * .27 + random.uniform(-.04, .04)), (1, 1, 1.08))
    for i in range(3): ball(.24, m, (.18 * math.cos(i * 2.1), .18 * math.sin(i * 2.1), .62))
    tube([(0, 0, .6), (.02, 0, .95), (.1, 0, 1.12)], .035, STEM()); leaf(GREEN(), .55, .28, (0, 0, .85), (.1, .2, 1.1))
def fruit_strawberry():
    lathe(curve([(0, -.9), (.2, -.8), (.55, -.2), (.68, .25), (.5, .58), (0, .62)], 40), mat('C3242B', .3, 'D33A35', 5, .5, .05, sss=.2, coat=.4))
    g = mat('E8CF7A', .5)
    prof = curve([(0, -.9), (.2, -.8), (.55, -.2), (.68, .25), (.5, .58), (0, .62)], 200)
    for i in range(110):
        z = -.72 + 1.2 * (i / 110); r = max(p[0] for p in prof if abs(p[1] - z) < .03); a = i * 2.399
        ball(.022, g, (r * math.cos(a), r * math.sin(a), z), (1, 1, 1.6))
    for i in range(7): leaf(GREEN(), .5, .13, (0, 0, .6), (-.35, 0, i * .9))
    tube([(0, 0, .6), (.04, 0, .92)], .035, GREEN())
def fruit_watermelon(): lathe(curve([(0, -.8), (.45, -.74), (.8, -.35), (.88, 0), (.8, .35), (.45, .74), (0, .8)], 40), mat('2F5E2C', .4, '86AE5C', 1.6, .15, stretch=(3, 3, .35), coat=.25)).rotation_euler = (0, 1.2, .2)
def veg_tomato():
    lathe(curve([(0, -.58), (.4, -.62), (.82, -.2), (.84, .15), (.6, .5), (.25, .52), (0, .42)], 40), mat('C5301F', .22, 'D4452A', 2, .6, sss=.25, coat=.5), lobes=6, lobe=.02)
    for i in range(5): leaf(GREEN('5B7F35'), .42, .07, (0, 0, .47), (-.05, 0, i * 1.257))
    tube([(0, 0, .45), (.05, 0, .72)], .035, GREEN())
def veg_carrot():
    lathe(curve([(0, -1.2), (.05, -1.1), (.18, -.5), (.29, .1), (.35, .45), (.25, .56), (0, .57)], 40), mat('DB6E22', .5, 'E5843A', 3, .5, .25, (1, 1, 7), sss=.15))
    for i in range(9): a = i * .7; tube([(0, 0, .5), (.1 * math.cos(a), .1 * math.sin(a), .85), (.32 * math.cos(a), .3 * math.sin(a), 1.2 + .05 * (i % 3))], .035, GREEN('5F9440'))
def veg_brinjal():
    o = lathe(curve([(0, -.95), (.35, -.9), (.62, -.5), (.55, .05), (.33, .5), (.2, .75), (0, .78)], 40), mat('3B1B45', .18, '4C2456', 2, .6, coat=.7), wob=.04)
    for i in range(5): leaf(GREEN('6C8A3F'), .5, .12, (0, 0, .8), (-.95, 0, i * 1.257))
    tube([(0, 0, .75), (.05, 0, 1.1)], .07, GREEN('6C8A3F'))
def veg_potato(): ball(.8, mat('B48B57', .75, 'C9A26C', 5, .5, .3), sc=(1.15, .8, .78), wob=.2, seed=3)
def veg_onion(): lathe(curve([(0, -.7), (.12, -.72), (.6, -.45), (.78, -.05), (.62, .35), (.22, .62), (.1, .85), (.06, 1.05), (0, 1.06)], 44), mat('9C4560', .3, 'B8677C', 2.5, .5, .08, (6, 6, .3), sss=.15, coat=.3))
def veg_cucumber(): o = lathe(curve([(0, -1.1), (.2, -1.05), (.33, -.7), (.36, 0), (.33, .7), (.2, 1.05), (0, 1.1)], 40), mat('3F6E2F', .4, '6B9748', 3, .5, .15, (5, 5, .6), coat=.25), bend=.1); o.rotation_euler = (0, 1.1, 0)
def veg_chilli(): 
    pts = [(t * 1.7 - .85, 0, .35 * math.sin(t * 2.6) - .1) for t in [i / 20 for i in range(21)]]
    tube(pts, .2, mat('B8211D', .2, coat=.6), lambda t: max(.05, 1 - t ** 1.6)); ball(.17, GREEN('5B7F35'), pts[0], (.7, 1, 1)); tube([pts[0], (-1.1, 0, .1)], .05, GREEN('5B7F35'))
def veg_peas():
    m = GREEN('7DAF4C', '6A9C3E'); o = lathe(curve([(0, -1.1), (.16, -.9), (.27, -.4), (.27, .4), (.16, .9), (0, 1.1)], 30), m, bend=.08); o.scale = (.6, 1, 1); o.location = (0, .15, 0); o.rotation_euler = (0, 1.25, 0)
    for i in range(6): ball(.2, GREEN('8FC257', '83B64C'), (-.62 + i * .25, -.12, -.2 + i * .083))
def chrysalis():
    tube([(-.9, 0, .95), (.9, 0, 1.02)], .06, STEM()); tube([(0, 0, .95), (0, 0, .75)], .03, STEM())
    lathe(curve([(0, -.85), (.12, -.7), (.36, -.1), (.42, .3), (.3, .65), (.08, .8), (0, .82)], 40), mat('8DB35E', .35, 'A9C878', 3, .5, .05, sss=.2, coat=.3), lobes=6, lobe=.03)
    for i in range(8): ball(.03, mat('D9B24A', .2, metal=1), (.4 * math.cos(i * .785), .4 * math.sin(i * .785), .36))
def egg(): lathe(curve([(0, -.8), (.35, -.74), (.62, -.3), (.6, .1), (.42, .55), (.18, .8), (0, .84)], 44), mat('E3C7A2', .5, 'E9D2B2', 4, .5, .04, sss=.2))
WHITE = lambda c='EFEBE2': mat(c, .22, coat=.6)
def cup(): lathe(curve([(0, -.55), (.4, -.55), (.52, -.3), (.6, .55)], 30), WHITE('DCE4E4'), solid=.05); tube([(.55, 0, .35), (.85, 0, .3), (.92, 0, 0), (.75, 0, -.25), (.52, 0, -.2)], .055, WHITE('DCE4E4'))
def bowl(): lathe(curve([(0, -.35), (.35, -.36), (.75, -.05), (.95, .35)], 30), WHITE('D9C7A8'), solid=.05)
def plate(): lathe(curve([(0, -.08), (.55, -.08), (.7, .0), (1, .1)], 30), WHITE(), solid=.04).rotation_euler = (.5, 0, 0)
def jug():
    g = mat('BFD8DD', .08, coat=1, alpha=.55); lathe(curve([(0, -.8), (.45, -.8), (.6, -.4), (.45, .3), (.4, .6), (.5, .85)], 36), g, solid=.04)
    tube([(.42, 0, .65), (.85, 0, .6), (.95, 0, .1), (.6, 0, -.35)], .055, g); lathe([(0, -.75), (.42, -.75), (.56, -.4), (.49, 0), (0, 0)], mat('8FC3DC', .1, alpha=.8))
STEEL = lambda: mat('C9CCCE', .22, metal=1)
def spoon(k=1): 
    o = ball(.34, STEEL(), (0, 0, .75 * k), (.75, .18, 1.1)); tube([(0, 0, .42 * k), (0, .03, 0), (0, 0, -1.05 * k)], .055, STEEL(), lambda t: .8 + .8 * t)
def fork():
    for i in range(4): tube([(-.21 + .14 * i, 0, 1.05), (-.21 + .14 * i, -.03, .55)], .035, STEEL())
    ball(.27, STEEL(), (0, 0, .45), (1, .16, .7)); tube([(0, 0, .35), (0, 0, -1.05)], .055, STEEL(), lambda t: .8 + .8 * t)
def key(): 
    bpy.ops.mesh.primitive_torus_add(major_radius=.3, minor_radius=.09, location=(0, 0, .65), rotation=(1.57, 0, 0)); m = mat('C7A24E', .3, metal=1); bpy.context.object.data.materials.append(m); smooth(bpy.context.object)
    tube([(0, 0, .35), (0, 0, -.9)], .08, m); cube((.3, .12, .12), m, (.18, 0, -.8), .02); cube((.24, .12, .12), m, (.15, 0, -.55), .02)
def coin(): 
    m = mat('C9A85A', .3, metal=1); lathe([(0, -.08), (.86, -.08), (.9, -.05), (.9, .05), (.86, .08), (.78, .08), (.76, .05), (0, .05)], m).rotation_euler = (1.1, 0, 0)
def stone(): ball(.8, mat('8E8C86', .8, 'A9A69E', 6, .5, .25), sc=(1.1, .85, .62), wob=.25, seed=9)
def woodblock(): cube((1.5, .75, .7), wood('CFA878'), bev=.05, rot=(0, 0, .5))
def ballobj(): ball(.85, mat('B9604A', .35, coat=.4))
def cork(): lathe([(0, -.6), (.42, -.6), (.46, -.55), (.55, .5), (.52, .6), (0, .6)], mat('B98B5C', .85, 'D2AB7C', 14, .4, .35))
def sponge(): cube((1.5, .85, .55), mat('E3C24E', .9, 'EBD06B', 22, .4, .9), bev=.09, rot=(0, 0, .4))
def feather(): 
    leaf(mat('D7DEE2', .8, 'B7C4CC', 9, .5, .3, (1, 8, 1)), 1.9, .3, (-.7, 0, -.75), (.75, 0, -.75)); 
def stick(): tube([(-.95, 0, -.35), (-.3, 0, -.05), (.3, 0, .08), (.95, 0, .4)], .11, mat('7A5636', .85, '9B7450', 4, .5, .5, (1, 6, 6)), lambda t: 1.2 - .5 * t); tube([(.2, 0, .05), (.4, 0, .4)], .06, STEM())
def paperclip(): tube([(-.6, 0, .2), (.5, 0, .2), (.68, 0, .02), (.5, 0, -.18), (-.7, 0, -.18), (-.88, 0, .06), (-.7, 0, .32), (.6, 0, .32), (.85, 0, .02), (.6, 0, -.32), (-.4, 0, -.32)], .04, STEEL())
def nail(): tube([(0, 0, .75), (0, 0, -.7)], .08, STEEL(), lambda t: 1 if t < .8 else .5); lathe([(0, .74), (.24, .74), (.24, .84), (0, .84)], STEEL())
def button(): 
    m = mat('A96E4D', .3, coat=.5); lathe([(0, -.06), (.8, -.06), (.88, 0), (.88, .1), (.74, .14), (.7, .06), (0, .06)], m).rotation_euler = (1.0, 0, 0)
    for x, y in ((-1, -1), (1, -1), (-1, 1), (1, 1)): ball(.09, mat('3A2417'), (x * .2, y * .2 * .54 - .06, y * .2 * .84 + .03))
def basket():
    m = mat('B88A54', .8, 'D3AA74', 9, .4, .5, (1, 1, 3))
    for i in range(9): z = -.5 + i * .11; bpy.ops.mesh.primitive_torus_add(major_radius=.68 + i * .025, minor_radius=.065, location=(0, 0, z)); o = bpy.context.object; o.data.materials.append(m); smooth(o)
    lathe([(0, -.5), (.68, -.5), (.86, .4)], m, solid=.03); tube([(.88 * math.cos(t), 0, .4 + .75 * math.sin(t)) for t in [math.pi * i / 20 for i in range(21)]], .05, m)
def pot(): 
    lathe([(0, -.8), (.42, -.8), (.58, .05), (.68, .05), (.7, .25), (.6, .25), (.56, .12), (0, .12)], mat('B9694A', .8, 'C67C5B', 6, .5, .1))
    lathe([(0, .16), (.57, .12)], mat('4B3424', .95, '6A4B34', 14, .5, .8))
def potplant():
    pot(); g = GREEN('6FA04A', '5A8A3C'); tube([(0, 0, .1), (.02, 0, .8)], .035, g)
    for i in range(7): leaf(g, .75, .2, (0, 0, .25 + i * .08), (.75 - i * .06, 0, i * 2.4))
def wateringcan():
    m = mat('8FAEA0', .35, coat=.3); lathe(curve([(0, -.55), (.52, -.55), (.55, 0), (.5, .4), (.3, .5)], 24), m, solid=.03)
    tube([(-.5, 0, -.3), (-.85, 0, .1), (-1.1, 0, .5)], .09, m); lathe([(0, 0), (.2, .12), (0, .13)], m).location = (-1.13, 0, .5); tube([(.5, 0, -.2), (.95, 0, 0), (.9, 0, .55), (.3, 0, .5)], .055, m)
def bead(): ball(.75, mat('D8A23A', .15, sss=.2, coat=1))
def acorn(): lathe(curve([(0, -.85), (.12, -.75), (.45, -.3), (.5, .15), (.4, .3)], 30), mat('A8733B', .3, 'BD894C', 3, .5, coat=.4)); lathe(curve([(.5, .1), (.58, .25), (.4, .5), (0, .6)], 24), mat('6F4E30', .9, '8B6642', 16, .4, .8), solid=.03); tube([(0, 0, .55), (.04, 0, .82)], .05, STEM())
def leafobj(): leaf(GREEN('6FA04A', '588A3B'), 1.7, .5, (-.6, -.2, -.65), (.95, 0, -.75)); tube([(-.6, -.2, -.65), (-.82, -.3, -.92)], .035, GREEN())
def bottle(): g = mat('9CC7B4', .08, coat=1, alpha=.6); lathe(curve([(0, -.95), (.4, -.95), (.44, -.5), (.42, .2), (.16, .6), (.15, .9)], 36), g, solid=.03); lathe([(0, .88), (.19, .88), (.19, 1.05), (0, 1.05)], mat('6E8F72', .5))
BLUE = lambda: mat('2F5F9E', .35, coat=.4)
def s_cube(): cube((1.15, 1.15, 1.15), BLUE(), bev=.02, rot=(0, 0, .6))
def s_sphere(): ball(.85, BLUE())
def flat(o):
    for p in o.data.polygons: p.use_smooth = len(p.vertices) == 4 and len(o.data.polygons) > 20
def s_cylinder(): bpy.ops.mesh.primitive_cylinder_add(vertices=96, radius=.55, depth=1.4); o = bpy.context.object; o.data.materials.append(BLUE()); flat(o)
def s_cone(): bpy.ops.mesh.primitive_cone_add(vertices=96, radius1=.7, depth=1.45); o = bpy.context.object; o.data.materials.append(BLUE())
def s_pyramid(): bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=.95, depth=1.35, rotation=(0, 0, .45)); bpy.context.object.data.materials.append(BLUE())
def s_prism(): bpy.ops.mesh.primitive_cylinder_add(vertices=3, radius=.75, depth=1.5, rotation=(0, 0, .35)); bpy.context.object.data.materials.append(BLUE())
def s_ovoid(): lathe(curve([(0, -.8), (.35, -.74), (.62, -.3), (.6, .1), (.42, .55), (.18, .8), (0, .84)], 44), BLUE())
def s_ellipsoid(): ball(.62, BLUE(), sc=(1, 1, 1.4))

MODELS = dict(apple=fruit_apple, orange=fruit_orange, lemon=fruit_lemon, pear=fruit_pear, banana=fruit_banana, mango=fruit_mango, grapes=fruit_grapes, strawberry=fruit_strawberry, watermelon=fruit_watermelon,
  tomato=veg_tomato, carrot=veg_carrot, brinjal=veg_brinjal, potato=veg_potato, onion=veg_onion, cucumber=veg_cucumber, chilli=veg_chilli, peas=veg_peas, egg=egg, chrysalis=chrysalis, cup=cup, bowl=bowl, plate=plate, jug=jug, spoon=spoon, fork=fork, key=key, coin=coin,
  stone=stone, block=woodblock, ball=ballobj, cork=cork, sponge=sponge, feather=feather, stick=stick, paperclip=paperclip, nail=nail, button=button, basket=basket, pot=pot, potplant=potplant, wateringcan=wateringcan, bead=bead, acorn=acorn, leaf=leafobj, bottle=bottle,
  cube=s_cube, sphere=s_sphere, cylinder=s_cylinder, cone=s_cone, pyramid=s_pyramid, prism=s_prism, ovoid=s_ovoid, ellipsoid=s_ellipsoid)
GL = json.load(open(os.path.join(HERE, 'glyphs.json')))
font = bpy.data.fonts.load(FONT)
SIL = json.load(open(FONT[:-4] + '.json'))

def glyph(name, code, col):
    def text(ext, bev):
        t = bpy.data.curves.new('t', 'FONT'); t.font = font; t.body = chr(int(code, 16)); t.size = 2; t.resolution_u = 6
        t.extrude = ext; t.bevel_depth = bev; t.align_x = 'CENTER'; return t
    o = add(text(.10, .012), mat('4A3424', .6, '5C4330', 5, .5, .1)); bpy.context.view_layer.update()
    # Body: the filled silhouette as a painted wooden plate behind the engraved lines.
    cu = bpy.data.curves.new('b', 'CURVE')
    for L in SIL[name]:
        n = cu.splines.new('POLY'); n.points.add(len(L) - 1); n.use_cyclic_u = True
        for p, (x, y) in zip(n.points, L): p.co = (x * 2, y * 2, 0, 1)
    cu.dimensions = '2D'; cu.fill_mode = 'BOTH'; cu.extrude = .085; cu.bevel_depth = .02
    b = add(cu, wood(col)); b.location.z = -.02
    for x in (o, b): x.rotation_euler = (math.radians(74), 0, math.radians(-9))

def frame(cam):
    bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get(); inv = cam.matrix_world.inverted()
    X, Y = [], []
    for o in S.objects:
        if o.type in ('MESH', 'CURVE', 'FONT'):
            e = o.evaluated_get(dg); me = e.to_mesh()
            for v in me.vertices: q = inv @ (e.matrix_world @ v.co); X.append(q.x); Y.append(q.y)
            e.to_mesh_clear()
    cam.data.ortho_scale = max(max(X) - min(X), max(Y) - min(Y)) * 1.06
    cam.location = cam.matrix_world @ Vector(((max(X) + min(X)) / 2, (max(Y) + min(Y)) / 2, 0))

names = sorted(list(MODELS) + list(GL))
names = [n for i, n in enumerate(names) if i % PARTS == PART and (not ONLY or n in ONLY)]
for n in names:
    cam = setup()
    try:
        MODELS[n]() if n in MODELS else glyph(n, *GL[n])
        frame(cam); S.render.filepath = os.path.join(OUT, n + '.png'); bpy.ops.render.render(write_still=True)
        print('DONE', n, flush=True)
    except Exception as e: print('FAILED', n, repr(e), flush=True)
