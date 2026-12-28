"""Briques de modélisation Blender. On raisonne en repère Roblox (Y en haut, -Z devant), en studs."""
import base64, math, os, random, struct
import bpy  # doit précéder bmesh
import bmesh
from mathutils import Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

VERS_BLENDER = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
VERS_ROBLOX = VERS_BLENDER.inverted()
rad = math.radians


def hexa(h):
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def lineaire(c):
    return tuple(v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in c)


def srgb(v):
    v = max(0.0, min(1.0, v))
    return v * 12.92 if v <= 0.0031308 else 1.055 * v ** (1 / 2.4) - 0.055


def place(x=0, y=0, z=0, rx=0, ry=0, rz=0):
    return Matrix.Translation((x, y, z)) @ Matrix.Rotation(rad(ry), 4, 'Y') @ Matrix.Rotation(rad(rx), 4, 'X') @ Matrix.Rotation(rad(rz), 4, 'Z')


class Forme:
    def __init__(self, bm, couleur):
        self.bm = bm
        couche = bm.loops.layers.float_color.new('Couleur')
        c = (*lineaire(couleur), 1)
        for f in bm.faces:
            for l in f.loops:
                l[couche] = c

    def bouger(self, m):
        self.bm.transform(m)
        return self


def boite(sx, sy, sz, x, y, z, c, b=0.08, seg=1, rx=0, ry=0, rz=0):
    """y = dessous de la boîte (rotation autour du centre)."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=(sx, sy, sz), verts=bm.verts)
    b = min(b, min(sx, sy, sz) * 0.45)
    if b > 0:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=b, segments=seg, profile=0.5, affect='EDGES')
    return Forme(bm, c).bouger(place(x, y + sy / 2, z, rx, ry, rz))


def tour(profil, c, x=0, y=0, z=0, seg=20, m=None, ouvert=False):
    """Surface de révolution : profil = [(rayon, hauteur), ...] de bas en haut."""
    bm = bmesh.new()
    anneaux = []
    for r, h in profil:
        if r <= 1e-5:
            anneaux.append([bm.verts.new((0, h, 0))])
        else:
            anneaux.append([bm.verts.new((r * math.cos(2 * math.pi * i / seg), h, r * math.sin(2 * math.pi * i / seg))) for i in range(seg)])
    for a, b in zip(anneaux, anneaux[1:]):
        for i in range(seg):
            j = (i + 1) % seg
            if len(a) == 1 and len(b) == 1:
                continue
            if len(a) == 1:
                bm.faces.new((a[0], b[i], b[j]))
            elif len(b) == 1:
                bm.faces.new((a[i], b[0], a[j]))
            else:
                bm.faces.new((a[i], b[i], b[j], a[j]))
    if len(anneaux[0]) > 1 and not ouvert:
        bm.faces.new(anneaux[0])
    if len(anneaux[-1]) > 1 and not ouvert:
        bm.faces.new(list(reversed(anneaux[-1])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return Forme(bm, c).bouger(m if m is not None else place(x, y, z))


def cyl(r, h, x, y, z, c, seg=20, b=0.08, m=None):
    b = min(b, r * 0.4, h * 0.4)
    return tour([(r - b, 0), (r, b), (r, h - b), (r - b, h)], c, x, y, z, seg, m)


def tube(points, rayons, c, seg=8):
    bm = bmesh.new()
    pts = [Vector(p) for p in points]
    if not hasattr(rayons, '__len__'):
        rayons = [rayons] * len(pts)
    axe = (pts[1] - pts[0]).normalized()
    u = axe.orthogonal().normalized()
    anneaux = []
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        u = (u - d * u.dot(d)).normalized()
        v = d.cross(u)
        anneaux.append([bm.verts.new(p + (u * math.cos(2 * math.pi * k / seg) + v * math.sin(2 * math.pi * k / seg)) * rayons[i]) for k in range(seg)])
    for a, b in zip(anneaux, anneaux[1:]):
        for k in range(seg):
            j = (k + 1) % seg
            bm.faces.new((a[k], a[j], b[j], b[k]))
    d0, d1 = (pts[0] - pts[1]).normalized(), (pts[-1] - pts[-2]).normalized()
    p0, p1 = bm.verts.new(pts[0] + d0 * rayons[0] * 0.5), bm.verts.new(pts[-1] + d1 * rayons[-1] * 0.7)
    for k in range(seg):
        j = (k + 1) % seg
        bm.faces.new((p0, anneaux[0][j], anneaux[0][k]))
        bm.faces.new((p1, anneaux[-1][k], anneaux[-1][j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return Forme(bm, c)


def boule(sx, sy, sz, x, y, z, c, sub=2, bruit=0, graine=0, rx=0, ry=0, rz=0):
    """Ellipsoïde de diamètres sx, sy, sz ; bruit > 0 donne un rocher ou un buisson."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=0.5)
    if bruit:
        for v in bm.verts:
            n = noise.noise(v.co * 3.1 + Vector((graine * 7.3, graine * 1.7, 0)))
            v.co *= 1 + bruit * n
    bmesh.ops.scale(bm, vec=(sx, sy, sz), verts=bm.verts)
    return Forme(bm, c).bouger(place(x, y, z, rx, ry, rz))


def anneau(R, r, x, y, z, couleurs, seg=24, sec=10, m=None):
    """Tore horizontal, coloré par quartiers."""
    morceaux = []
    n = len(couleurs)
    for q in range(n):
        bm = bmesh.new()
        pas = seg // n
        cercles = []
        for i in range(pas + 1):
            a = 2 * math.pi * (q * pas + i) / (n * pas)
            cercles.append([bm.verts.new(((R + r * math.cos(t)) * math.cos(a), r * math.sin(t), (R + r * math.cos(t)) * math.sin(a))) for t in (2 * math.pi * k / sec for k in range(sec))])
        for a, b in zip(cercles, cercles[1:]):
            for k in range(sec):
                bm.faces.new((a[k], a[(k + 1) % sec], b[(k + 1) % sec], b[k]))
        morceaux.append(Forme(bm, couleurs[q]).bouger(m if m is not None else place(x, y, z)))
    return morceaux


def plaque(contour, ep, c, m, b=0.0):
    """Extrusion d'un contour 2D (x, y) sur l'épaisseur ep (axe z)."""
    bm = bmesh.new()
    f = bm.faces.new([bm.verts.new((x, y, -ep / 2)) for x, y in contour])
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    bmesh.ops.translate(bm, vec=(0, 0, ep), verts=[e for e in r['geom'] if isinstance(e, bmesh.types.BMVert)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if b:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=b, segments=1, affect='EDGES')
    return Forme(bm, c).bouger(m)


def aplatir(liste):
    for e in liste:
        if isinstance(e, (list, tuple)):
            yield from aplatir(e)
        else:
            yield e


def matiere():
    m = bpy.data.materials.get('Peinture')
    if not m:
        m = bpy.data.materials.new('Peinture')
        m.use_nodes = True
        noeuds = m.node_tree.nodes
        attr = noeuds.new('ShaderNodeVertexColor')
        attr.layer_name = 'Couleur'
        bsdf = next(n for n in noeuds if n.type == 'BSDF_PRINCIPLED')
        bsdf.inputs['Roughness'].default_value = 0.65
        m.node_tree.links.new(attr.outputs['Color'], bsdf.inputs['Base Color'])
    return m


def fusionner(nom, formes, lisse=40, subdiv=0, fondre=None):
    """Assemble des formes en un objet Blender. fondre = taille de voxel pour une union organique."""
    bm = bmesh.new()
    bm.loops.layers.float_color.new('Couleur')
    for f in aplatir(formes):
        me = bpy.data.meshes.new('tmp')
        f.bm.to_mesh(me)
        bm.from_mesh(me)
        bpy.data.meshes.remove(me)
        f.bm.free()
    bm.transform(VERS_BLENDER)
    me = bpy.data.meshes.new(nom)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(nom, me)
    bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    if fondre:
        c = me.color_attributes['Couleur'].data[0].color[:]
        for t, props in (('REMESH', dict(mode='VOXEL', voxel_size=fondre)), ('SMOOTH', dict(factor=0.6, iterations=8))):
            mod = o.modifiers.new(t, t)
            for k, v in props.items():
                setattr(mod, k, v)
        appliquer(o)
        me = o.data
        if 'Couleur' in me.color_attributes:
            me.color_attributes.remove(me.color_attributes['Couleur'])
        couche = me.color_attributes.new('Couleur', 'FLOAT_COLOR', 'CORNER')
        for d in couche.data:
            d.color = c
    if subdiv:
        mod = o.modifiers.new('s', 'SUBSURF')
        mod.levels = subdiv
        appliquer(o)
    me = o.data
    me.shade_smooth()
    me.set_sharp_from_angle(angle=rad(lisse))
    me.materials.clear()
    me.materials.append(matiere())
    return o


def appliquer(o):
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    o.modifiers.clear()
    o.data = me


def alleger(o, triangles):
    n = sum(len(p.vertices) - 2 for p in o.data.polygons)
    if n > triangles:
        m = o.modifiers.new('d', 'DECIMATE')
        m.ratio = triangles / n
        appliquer(o)
        o.data.shade_smooth()


def ombrer(objets, sol, portee, force=0.5, rayons=28):
    """Occlusion ambiante + léger dégradé vertical, cuits dans les couleurs."""
    sommets, faces = [], []
    for o in objets:
        base = len(sommets)
        sommets += [v.co.copy() for v in o.data.vertices]
        faces += [[base + i for i in p.vertices] for p in o.data.polygons]
    if sol is not None:
        base = len(sommets)
        sommets += [Vector((sx * 500, sy * 500, sol)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        faces.append([base, base + 1, base + 2, base + 3])
    arbre = BVHTree.FromPolygons(sommets, faces)
    alea = random.Random(4)
    dirs = []
    while len(dirs) < rayons:
        d = Vector([alea.uniform(-1, 1) for _ in range(3)])
        if 0.1 < d.length < 1:
            dirs.append(d.normalized())
    for o in objets:
        me = o.data
        normales = [n.vector.copy() for n in me.corner_normals]
        couche = me.color_attributes['Couleur'].data
        memo = {}
        for i, l in enumerate(me.loops):
            n = normales[i]
            cle = (l.vertex_index, round(n.x, 1), round(n.y, 1), round(n.z, 1))
            if cle not in memo:
                depart = me.vertices[l.vertex_index].co + n * 0.03
                total = occ = 0
                for d in dirs:
                    p = d.dot(n)
                    if p < 0:
                        d, p = -d, -p
                    total += p
                    _, _, _, dist = arbre.ray_cast(depart, d, portee)
                    if dist is not None:
                        occ += p * (1 - dist / portee) ** 0.5
                memo[cle] = 1 - force * occ / total
            c = couche[i].color
            k = memo[cle]
            # les creux tirent vers le violet plutôt que vers le gris
            couche[i].color = (c[0] * k ** 1.15, c[1] * k ** 1.3, c[2] * k, 1)


def exporter(o, chemin_glb=None):
    """Données compactes : sommets int16, normales int8, couleurs uint8, triangles uint16 x9 (v, n, c)."""
    me = o.data
    me.calc_loop_triangles()
    co = [VERS_ROBLOX @ v.co for v in me.vertices]
    mini = Vector([min(c[i] for c in co) for i in range(3)])
    maxi = Vector([max(c[i] for c in co) for i in range(3)])
    centre, demi = (mini + maxi) / 2, (maxi - mini) / 2
    couche = me.color_attributes['Couleur'].data
    cn = me.corner_normals
    normales, couleurs, tris = {}, {}, []
    for t in me.loop_triangles:
        ligne = [t.vertices[i] for i in range(3)]
        for li in t.loops:
            n = (VERS_ROBLOX.to_3x3() @ cn[li].vector).normalized()
            q = tuple(round(v * 40) for v in n)
            ligne.append(normales.setdefault(q, len(normales)))
        for li in t.loops:
            c = tuple(min(255, round(srgb(v) * 255 / 5) * 5) for v in couche[li].color[:3])
            ligne.append(couleurs.setdefault(c, len(couleurs)))
        tris.append(ligne)
    assert len(co) < 60000 and len(tris) < 20000, (o.name, len(co), len(tris))
    b = struct.pack('<4H', len(co), len(normales), len(couleurs), len(tris))
    b += struct.pack('<6f', *centre, *(max(d, 1e-4) for d in demi))
    for c in co:
        b += struct.pack('<3h', *(round((c[i] - centre[i]) / max(demi[i], 1e-4) * 32767) for i in range(3)))
    for n in normales:
        b += struct.pack('<3b', *n)
    for c in couleurs:
        b += struct.pack('<3B', *c)
    for t in tris:
        b += struct.pack('<9H', *t)
    return base64.b64encode(b).decode(), len(tris)
