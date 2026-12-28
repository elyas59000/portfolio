"""Tous les modèles de Poulpagaille. Lancer : python3 modeles.py <dossier_sortie_blend_glb>"""
import shutil, sys
from outils import *

CREME, CORAIL, LAGON, MIEL = map(hexa, ('fff1d6', 'f06e5c', '34969c', 'f5be54'))
BOIS, BOIS2, SABLE, PIERRE = map(hexa, ('c08a58', '7c5439', 'eccb94', 'd3c8bb'))
FEUILLE, FEUILLE2, METAL, ENCRE = map(hexa, ('5da35a', '88bf5c', '8b94a0', '30263f'))
ROSE, MENTHE, BLANC, OR = map(hexa, ('f5a6b4', 'b4e2be', 'fbfaf5', 'ffc83c'))
ROCHE, MUR, BLEU = map(hexa, ('927f96', 'eed2bc', '4a74b4'))
NEUTRE, CLAIR, OMBRE = (0.86,) * 3, (1, 1, 1), (0.72,) * 3  # pièces teintées dans le jeu
MODELES = {}


def modele(nom, fixe=(), teinte=(), lisse=40, sol=0, portee=3, force=0.5, fondre=None, max_tris=None):
    objets = []
    for formes, est_teinte in ((fixe, False), (teinte, True)):
        formes = list(aplatir(formes))
        if formes:
            o = fusionner(nom + ('_teinte' if est_teinte else ''), formes, lisse)
            objets.append((o, est_teinte))
    ombrer([o for o, _ in objets], sol, portee, force)
    MODELES[nom] = objets


def objet_fini(nom, objets, sol=None, portee=1.5, force=0.45):
    ombrer([o for o, _ in objets], sol, portee, force)
    MODELES[nom] = objets


def cercle(n, r, x=0, z=0, a0=0):
    for i in range(n):
        a = 2 * math.pi * i / n + a0
        yield i, a, x + math.cos(a) * r, z + math.sin(a) * r


# ------------------------------------------------------------------ personnages
def poulpe():
    # corps : union organique, puis taches ajoutées
    corps = fusionner('corps', [
        boule(3.0, 3.3, 3.2, 0, 1.3, 0.35, NEUTRE, 4, rx=14),
        boule(2.2, 2.2, 2.2, 0, 2.2, 0.75, NEUTRE, 3),
        boule(2.6, 1.6, 2.6, 0, -0.25, 0, NEUTRE, 3),
        [boule(1.2, 1.15, 1.0, s * 0.72, 0.95, -0.95, NEUTRE, 3) for s in (-1, 1)],
        tube([(0.95, 0.1, -0.7), (1.25, 0.05, -1.15), (1.35, 0.15, -1.5)], [0.4, 0.33, 0.36], NEUTRE, 12),
    ], fondre=0.13)
    alleger(corps, 4200)
    deco = [
        [boule(0.5, 0.3, 0.12, s * 1.12, 0.35, -1.0, CLAIR, 2, ry=-s * 38) for s in (-1, 1)],
        # paupières : air espiègle
        [boule(1.12, 0.55, 0.95, s * 0.74, 1.33, -1.13, OMBRE, 3, rz=s * 16, rx=-14) for s in (-1, 1)],
    ]
    d = fusionner('deco', deco)
    bpy.ops.object.select_all(action='DESELECT')
    d.select_set(True); corps.select_set(True)
    bpy.context.view_layer.objects.active = corps
    bpy.ops.object.join()
    corps.name = 'poulpe_corps'
    objet_fini('poulpe_corps', [(corps, True)])
    yeux = fusionner('poulpe_yeux', [
        [boule(0.98, 1.0, 0.9, s * 0.72, 0.95, -1.2, BLANC, 3) for s in (-1, 1)],
        [boule(0.5, 0.62, 0.3, s * 0.66, 0.9, -1.56, ENCRE, 3) for s in (-1, 1)],
        [boule(0.18, 0.18, 0.12, s * 0.66 + 0.1, 1.05, -1.71, BLANC, 2) for s in (-1, 1)],
        tube([(-0.3, 0.33, -1.46), (-0.05, 0.2, -1.52), (0.35, 0.36, -1.46)], [0.05, 0.07, 0.05], ENCRE, 6),
    ])
    objet_fini('poulpe_yeux', [(yeux, False)], force=0.2)
    # tentacules : longés selon z, extrémité intérieure à +z
    def segment(nom, pts, ray, n):
        ventouses = []
        for i in range(n):
            t = (i + 0.5) / n
            z = pts[0][2] + (pts[-1][2] - pts[0][2]) * t
            k = t * (len(pts) - 1); j = min(int(k), len(pts) - 2)
            r = ray[j] + (ray[j + 1] - ray[j]) * (k - j)
            y = pts[j][1] + (pts[j + 1][1] - pts[j][1]) * (k - j)
            for s in (-1, 1):
                ventouses.append(boule(r * 0.6, r * 0.35, r * 0.6, s * r * 0.4, y - r * 0.88, z, CLAIR, 1))
        o = fusionner(nom, [tube(pts, ray, NEUTRE, 12), ventouses], 60)
        objet_fini(nom, [(o, True)], force=0.35)
    segment('poulpe_tentacule', [(0, 0, 1.0), (0, 0.03, 0.5), (0, 0.02, 0), (0, 0, -0.5), (0, 0, -0.9)], [0.56, 0.5, 0.43, 0.37, 0.32], 4)
    segment('poulpe_bout', [(0, 0, 0.8), (0, 0, 0.4), (0, 0.02, 0), (0, 0.1, -0.4), (0, 0.3, -0.75), (0, 0.55, -0.9)], [0.33, 0.29, 0.23, 0.17, 0.12, 0.07], 4)


def robot():
    BEIGE, EPONGE = hexa('fff0cf'), hexa('9bd66b')
    f = [
        # corps : un seau de ménage renversé
        tour([(2.45, -1.6), (2.62, -1.3), (2.6, -0.6), (2.4, 0.5), (2.0, 1.7), (1.55, 2.4), (0, 2.5)], MIEL, seg=32),
        tour([(2.62, 0.0), (2.72, 0.1), (2.62, 0.55), (2.45, 0.6)], LAGON, seg=32), cyl(2.75, 0.4, 0, -1.9, 0, METAL, 32),
        # serpillière tournante
        [boule(1.15, 0.95, 1.15, x, -2.2, z, (BEIGE, hexa('ecd9b4'))[i % 2], 2, 0.3, i) for i, a, x, z in cercle(14, 2.35)],
        cyl(2.3, 0.7, 0, -2.5, 0, hexa('ecd9b4'), 24),
        # cou et tête carrée
        cyl(0.8, 0.5, 0, 2.35, 0, METAL, 20),
        boite(4.0, 2.1, 3.2, 0, 2.75, 0, BEIGE, 0.55, 4), boite(3.2, 1.25, 0.6, 0, 2.95, -1.5, ENCRE, 0.2, 3),
        [boite(0.6, 1.5, 1.7, s * 2.25, 3.05, 0, EPONGE, 0.15, 2) for s in (-1, 1)], [boite(0.2, 1.52, 1.72, s * 2.55, 3.04, 0, hexa('4f9a58'), 0.05) for s in (-1, 1)],
        cyl(0.75, 0.25, 0, 4.75, 0, METAL, 20), [boite(0.3, 0.1, 1.6, x, 4.83, 0.6, LAGON, 0.04) for x in (-1.2, 1.2)],
        # grille et tableau de bord
        [boite(1.5 - i * 0.12, 0.12, 0.3, 0, 1.62 - i * 0.25, -2.0 - i * 0.075, BOIS2, 0.04) for i in range(4)],
        boite(1.5, 0.8, 0.35, 0, -1.05, -2.5, BEIGE, 0.1, 2), [boule(0.26, 0.26, 0.2, -0.4 + i * 0.4, -0.65, -2.7, c, 2) for i, c in enumerate((CORAIL, LAGON, EPONGE))],
        # bidons de savon et tuyau
        [cyl(0.85, 2.6, s * 0.95, -1.0, 2.75, c, 20, 0.3) for s, c in ((-1, ROSE), (1, LAGON))], [cyl(0.35, 0.4, s * 0.95, 1.6, 2.75, BLANC, 14) for s in (-1, 1)],
        boite(3.6, 0.3, 0.9, 0, 0.3, 2.4, BOIS2),
        tube([(0.95, 1.9, 2.75), (1.5, 2.5, 2.9), (2.3, 2.3, 2.2), (2.8, 1.6, 1.0), (2.75, 1.1, 0)], 0.16, CORAIL, 8),
        # bras
        [boule(1.1, 1.1, 1.1, s * 2.4, 1.0, 0, LAGON, 3) for s in (-1, 1)],
        [tube([(s * 2.5, 1.0, 0), (s * 3.05, 0.5, -0.7), (s * 3.0, 0.4, -1.7), (s * 2.6, 0.8, -2.75)], [0.3, 0.29, 0.27, 0.24], CORAIL, 10) for s in (-1, 1)],
        [boule(0.8, 0.8, 0.8, s * 2.58, 0.85, -2.8, BEIGE, 3) for s in (-1, 1)],
        # balai
        cyl(0.15, 5.6, -2.58, -1.6, -2.8, BOIS, 10), boite(2.5, 0.45, 0.6, -2.58, -1.75, -2.8, CORAIL, 0.12, 2),
        [boite(0.17, 0.9, 0.5, -2.58 - 1.1 + i * 0.2, -2.6, -2.8, SABLE, 0.03, rz=(i - 5.5) * 1.6) for i in range(12)],
        # plumeau
        tube([(2.58, 0.4, -2.7), (2.58, 2.4, -3.4)], 0.13, BOIS, 8), boule(1.5, 1.6, 1.5, 2.58, 3.1, -3.65, ROSE, 3, 0.5, 2), [boule(0.7, 0.9, 0.7, 2.58 + math.cos(a) * 0.55, 2.7, -3.55 + math.sin(a) * 0.55, (ROSE, CORAIL)[i % 2], 2, 0.4, i) for i, a, _, _ in cercle(6, 1)],
    ]
    modele('robot', f, sol=None, portee=2)


# ------------------------------------------------------------------ butin
def butin():
    croise = [tube([(math.cos(a) * r0, y0, math.sin(a) * r0), (math.cos(a + s * 0.8) * r1, y1, math.sin(a + s * 0.8) * r1)], 0.03, BOIS2, 4)
              for a in [i * math.pi / 4 for i in range(8)] for s in (-1, 1) for r0, y0, r1, y1 in ((0.14, 0.1, 0.55, 1.28),)]
    modele('cornet', [tour([(0.03, 0), (0.12, 0.05), (0.56, 1.3), (0.62, 1.34), (0.62, 1.48), (0, 1.48)], hexa('dc9f58'), seg=18), croise,
                      boule(1.35, 1.15, 1.35, 0, 1.75, 0, ROSE, 3, 0.12, 1), boule(1.12, 1, 1.12, 0.06, 2.45, 0.02, MENTHE, 3, 0.12, 2),
                      [boule(0.34, 0.4, 0.34, x, 1.42, z, ROSE, 2) for _, a, x, z in cercle(7, 0.55)],
                      boule(0.36, 0.36, 0.36, 0.1, 3.05, 0, CORAIL, 2), tube([(0.1, 3.2, 0), (0.18, 3.45, 0.02), (0.36, 3.55, 0.03)], 0.03, FEUILLE, 5),
                      cyl(0.09, 1.1, 0, 0, 0, BOIS2, 8, m=place(-0.3, 2.4, 0.15, rz=22))], sol=None, portee=1)
    modele('sardines', [boite(2, 0.6, 1.3, 0, 0, 0, METAL, 0.24, 4), boite(1.86, 0.1, 1.16, 0, 0.56, 0, LAGON, 0.05, 2),
                        plaque([(-0.62, 0), (-0.3, 0.24), (0.15, 0.24), (0.42, 0.04), (0.68, 0.24), (0.68, -0.24), (0.42, -0.04), (0.15, -0.24), (-0.3, -0.24)], 0.06, MIEL, place(0, 0.68, 0, rx=-90)),
                        boule(0.1, 0.06, 0.1, -0.33, 0.72, -0.06, ENCRE, 1),
                        anneau(0.16, 0.04, 0.8, 0.7, 0.35, [METAL], 12, 6)], sol=None, portee=1)
    modele('bouee', [anneau(1.3, 0.44, 0, 0.45, 0, [CORAIL, BLANC] * 4, 40, 12),
                     [tube([(math.cos(a) * 1.8, 0.45, math.sin(a) * 1.8), (math.cos(a + 0.39) * 1.98, 0.38, math.sin(a + 0.39) * 1.98), (math.cos(a + 0.785) * 1.8, 0.45, math.sin(a + 0.785) * 1.8)], 0.05, MIEL, 6) for a in [i * math.pi / 4 for i in range(8)]]], sol=None, portee=1)
    pointes = []
    for i, a, x, z in cercle(6, 0.92):
        m = place(x, 0.5, z, ry=90 - math.degrees(a))
        pointes.append(plaque([(-0.44, 0), (0.44, 0), (0.3, 0.45), (0, 1.0), (-0.3, 0.45)], 0.12, OR, m, 0.03))
        pointes.append(boule(0.34, 0.34, 0.34, x * 1.02, 1.6, z * 1.02, hexa('fdf0f4'), 2))
        pointes.append(boule(0.26, 0.34, 0.2, x * 1.12, 0.8, z * 1.12, (CORAIL, LAGON)[i % 2], 2, ry=90 - math.degrees(a)))
    modele('couronne', [tour([(0.9, 0), (1.06, 0.05), (1.06, 0.18), (1.0, 0.25), (1.0, 0.45), (1.05, 0.55), (0.88, 0.55), (0.86, 0.1)], OR, seg=30),
                        boule(1.75, 1.3, 1.75, 0, 0.55, 0, hexa('7f3f78'), 3), pointes], sol=None, portee=1)
    modele('ampoule', [tour([(0, 0), (0.3, 0), (0.45, 0.2), (0.7, 0.3)] + [(0.7 + 0.07 * (i % 2), 0.35 + i * 0.12) for i in range(7)] + [(0.85, 1.25), (0, 1.25)], METAL, seg=24)], sol=None, portee=1)
    pav = [(0.13, 0), (0.2, 0.6), (0.36, 1.1), (0.7, 1.6), (1.25, 1.95), (1.32, 2.0), (1.2, 1.98), (0.6, 1.5), (0.1, 0.9), (0, 0.8)]
    modele('gramophone', [boite(2.4, 0.25, 2.4, 0, 0, 0, BOIS2, 0.08), boite(2.15, 0.85, 2.15, 0, 0.22, 0, BOIS, 0.08), boite(2.4, 0.2, 2.4, 0, 1.05, 0, BOIS2, 0.07),
                          [boite(0.7, 0.45, 0.06, -0.5 + i, 0.42, -1.09, OR, 0.02) for i in range(2)],
                          cyl(0.95, 0.09, 0, 1.27, -0.1, ENCRE, 30, 0.02), cyl(0.3, 0.05, 0, 1.36, -0.1, CORAIL, 20, 0.01),
                          tube([(0.95, 1.2, 0.95), (0.95, 2.0, 0.95), (0.6, 2.5, 0.85), (0.2, 2.6, 0.7)], [0.12, 0.11, 0.12, 0.14], OR, 10),
                          tube([(0.95, 1.7, 0.95), (0.5, 1.75, 0.3), (0.3, 1.45, 0.1)], 0.07, METAL, 8),
                          tour(pav, OR, seg=16, m=place(0.25, 2.55, 0.8, rx=-52)),
                          tube([(1.2, 0.65, 0.3), (1.55, 0.65, 0.3), (1.55, 0.3, 0.3), (1.8, 0.3, 0.3)], 0.06, METAL, 6)], sol=None, portee=1.5)
    modele('frites', [tour([(0.42, 0), (0.62, 0.8), (0.56, 0.8), (0.4, 0.2), (0, 0.2)], CORAIL, seg=4, m=place(0, 0, 0, ry=45)),
                      [boite(0.13, 1.0, 0.13, -0.32 + (i % 5) * 0.16, 0.25 + (i * 7 % 5) * 0.06, -0.2 + (i // 5) * 0.2, (MIEL, hexa('f8d070'))[i % 2], 0.02, rz=(i % 5 - 2) * -7, rx=(i // 5 - 1) * 9) for i in range(15)]], sol=None, portee=0.8)


# ------------------------------------------------------------------ plage et place
def mobilier():
    tr, fl = [], []
    axe = [(0.0, 0, 0), (0.12, 3.2, 0), (0.5, 6.6, 0), (1.1, 10, 0), (1.9, 13.4, 0), (2.1, 14.2, 0)]
    for i in range(14):
        t = i / 13
        x, y = 1.9 * t * t, 13.6 * t
        r = 0.88 - 0.38 * t
        tr.append(tour([(r * 0.86, 0), (r * 1.12, 0.95), (r * 0.8, 1.1)], (BOIS, hexa('ad7a4c'))[i % 2], x, y, 0, 12))
    for i in range(9):
        a = i * 2 * math.pi / 9
        bm = bmesh.new()
        n, lignes = 9, []
        for k in range(n + 1):
            t = k / n
            d, h = 5.6 * t, 1.5 * math.sin(t * 2.0) - 3.0 * t * t
            w = 1.05 * math.sin(math.pi * min(1, 0.12 + t * 0.88)) ** 0.7 * (1.12 if k % 2 else 0.8) + 0.02
            lignes.append([bm.verts.new((d, h - 0.35 * w, -w)), bm.verts.new((d, h + 0.08, 0)), bm.verts.new((d, h - 0.35 * w, w)), bm.verts.new((d, h - 0.1, 0))])
        for p, q in zip(lignes, lignes[1:]):
            for k in range(4):
                bm.faces.new((p[k], q[k], q[(k + 1) % 4], p[(k + 1) % 4]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        fl.append(Forme(bm, (FEUILLE, FEUILLE2, hexa('6eb060'))[i % 3]).bouger(place(1.95, 14.2, 0, ry=math.degrees(a), rz=(i % 3) * 7)))
    noix = [boule(0.95, 1.0, 0.95, 1.95 + math.cos(a) * 0.7, 13.7, math.sin(a) * 0.7, BOIS2, 2) for a in (0.3, 2.2, 4.4)]
    modele('palmier', [tr, fl, noix], portee=2.5)

    modele('lampadaire', [tour([(0.95, 0), (0.95, 0.35), (0.6, 0.6), (0.42, 1.5), (0.28, 2), (0.22, 9), (0.4, 9.2), (0.4, 9.5), (0.7, 9.8), (0.75, 10), (0, 10)], LAGON, seg=14),
                          [tube([(0, 8, 0), (s * 0.9, 8.1, 0), (s * 1.15, 8.5, 0), (s * 0.95, 8.75, 0)], 0.08, LAGON, 6) for s in (-1, 1)],
                          tour([(0.5, 11.5), (0.62, 11.6), (0.2, 11.95), (0.12, 12.2), (0, 12.3)], LAGON, seg=14)])
    chaise = lambda x: [cyl(0.95, 0.28, x, 1.45, 0, CORAIL, 18, 0.1), tour([(0.75, 0), (0.7, 0.12), (0.12, 0.3), (0.12, 1.5)], METAL, x, 0, 0, 14)]
    modele('table', [tour([(1.3, 0), (1.25, 0.15), (0.3, 0.45), (0.22, 2.8)], METAL, seg=18), cyl(2.5, 0.38, 0, 2.82, 0, CREME, 30, 0.12), cyl(2.54, 0.12, 0, 2.9, 0, LAGON, 30, 0.04), chaise(-4), chaise(4)])

    lattes = [boite(2.9, 0.16, 0.42, 0, 1.45, 1.85 - i * 0.5, CLAIR if i % 2 else NEUTRE, 0.05, 2) for i in range(8)]
    dos = [boite(2.9, 0.42, 0.16, 0, 1.75 + i * 0.4, -2.12 - i * 0.36, CLAIR if i % 2 else NEUTRE, 0.05, 2, rx=-42) for i in range(7)]
    cadre = [[tube([(s * 1.5, 1.42, 2.05), (s * 1.5, 1.42, -1.95), (s * 1.5, 4.5, -4.75)], 0.13, BOIS, 8),
              tube([(s * 1.5, 1.4, 1.6), (s * 1.5, 0, 1.75)], 0.13, BOIS, 8), tube([(s * 1.5, 1.4, -1.7), (s * 1.5, 0, -1.7)], 0.13, BOIS, 8),
              tube([(s * 1.5, 3.3, -3.65), (s * 1.5, 0, -4.1)], 0.1, BOIS, 8)] for s in (-1, 1)]
    modele('transat', [cadre, tube([(-1.5, 4.5, -4.75), (1.5, 4.5, -4.75)], 0.12, BOIS, 8), boite(2.1, 0.55, 0.9, 0, 3.7, -4.1, CREME, 0.22, 3, rx=-42)], [lattes, dos])

    toile_b, toile_t, n = [], [], 10
    for i in range(n):
        bm = bmesh.new()
        prof = [(0.0, 9.4), (1.6, 9.1), (3.2, 8.4), (4.6, 7.35), (4.6, 6.95)]
        cols = []
        for a in (i, i + 0.5, i + 1):
            cols.append([bm.verts.new((r * math.cos(2 * math.pi * a / n) * (0.965 if a % 1 else 1), h - (0.18 if a % 1 and r > 4 and h < 7 else 0), r * math.sin(2 * math.pi * a / n) * (0.965 if a % 1 else 1))) for r, h in prof])
        for p, q in zip(cols, cols[1:]):
            for k in range(4):
                if k == 0:
                    bm.faces.new((p[0], q[1], p[1]))
                else:
                    bm.faces.new((p[k], q[k], q[k + 1], p[k + 1]))
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.1)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        (toile_t if i % 2 else toile_b).append(Forme(bm, NEUTRE if i % 2 else CREME))
    modele('parasol', [cyl(0.17, 9.4, 0, 0, 0, BOIS, 10), cyl(0.9, 0.35, 0, 0, 0, PIERRE, 18, 0.12), boule(0.5, 0.5, 0.5, 0, 9.6, 0, OR, 2), toile_b,
                       [tube([(0, 7.2, 0), (x, 7.9, z)], 0.05, METAL, 5) for _, a, x, z in cercle(5, 3.6)]], toile_t)

    s2, s3 = hexa('e2b87a'), hexa('efc98c')
    tour_ = lambda x, z, r, h: [tour([(r * 1.15, 0), (r, 0.3), (r * 0.95, h), (r * 1.15, h + 0.12), (r * 1.15, h + 0.4), (0, h + 0.4)], s3, x, 0, z, 14),
                                [boite(0.26, 0.3, 0.26, a, h + 0.38, b, s3, 0.05, ry=-math.degrees(t)) for _, t, a, b in cercle(6, r * 0.95, x, z)]]
    modele('chateau', [boule(6, 0.9, 6, 0, 0.05, 0, s2, 3, 0.25, 3), boite(3.6, 1.5, 3.6, 0, 0, 0, s2, 0.12, 2), [tour_(x, z, 0.62, 2.1) for x in (-1.6, 1.6) for z in (-1.6, 1.6)], tour_(0, 0, 0.95, 3.0),
                       [boite(0.4, 0.35, 0.35, -0.7 + i * 0.7, 1.45, s * 1.65, s3, 0.06) for i in range(3) for s in (-1, 1)],
                       boite(1, 1.0, 0.12, 0, 0, -1.83, BOIS2, 0.05), cyl(0.05, 1.7, 0, 3.4, 0, BOIS, 6, 0.01),
                       plaque([(0, 0), (0.95, 0.3), (0, 0.62)], 0.07, CORAIL, place(0.03, 4.4, 0)),
                       boule(0.7, 0.3, 0.6, 1.1, 1.55, -0.3, ROSE, 2, ry=30)], portee=2)
    modele('affiche', [[tube([(s * 2, 0, 0.1), (s * 2, 3.2, 0.1)], 0.22, BOIS, 8) for s in (-1, 1)], boite(6.3, 6.3, 0.35, 0, 2.85, 0.15, BOIS2, 0.1), [boite(6.5, 0.35, 0.6, 0, y, 0, BOIS, 0.1) for y in (2.75, 8.9)],
                       [boite(0.35, 6.3, 0.6, s * 3.1, 2.85, 0, BOIS, 0.1) for s in (-1, 1)], [boule(0.22, 0.22, 0.2, s * 3.1, y, -0.32, OR, 1) for s in (-1, 1) for y in (2.95, 9.05)]])
    modele('cloche', [[tour([(0.85, 0), (0.85, 0.3), (0.5, 0.5), (0.4, 10)], BOIS2, x, 0, 0, 12) for x in (-3.5, 3.5)], boite(9, 0.8, 1, 0, 10, 0, BOIS2, 0.15), plaque([(-5, 0), (5, 0), (0, 1.8)], 2.6, LAGON, place(0, 10.75, 0), 0.1),
                      [tube([(s * 3.4, 8.4, 0), (s * 2, 10, 0)], 0.2, BOIS2, 8) for s in (-1, 1)],
                      tour([(1.75, 6.2), (1.8, 6.4), (1.45, 6.9), (1.15, 8), (1.0, 9), (0.6, 9.5), (0.2, 9.6), (0.2, 10)], OR, seg=28), boule(0.6, 0.6, 0.6, 0, 6.15, 0, BOIS2, 2), tube([(0, 6, 0), (0.1, 5, 0), (0, 4, 0)], 0.09, CREME, 6), boule(0.3, 0.45, 0.3, 0, 3.8, 0, CORAIL, 2)])
    def caisse(t):
        n = 5
        l = t / n
        f = [boite(t - 0.35, t - 0.35, t - 0.35, 0, 0.17, 0, BOIS2, 0)]
        for i in range(n):
            u = -t / 2 + l * (i + 0.5)
            c = (BOIS, hexa('cc9663'), hexa('b47e4e'))[i % 3]
            f += [boite(l * 0.94, t - 0.3, t - 0.16, u, 0.1, 0, c, 0.04), boite(t - 0.16, t - 0.3, l * 0.94, 0, 0.1, u, c, 0.04), boite(l * 0.94, 0.15, t - 0.1, u, t - 0.24, 0, c, 0.04)]
        for s in (-1, 1):
            for r in (-1, 1):
                f += [boite(0.5, t, 0.5, s * (t / 2 - 0.22), 0, r * (t / 2 - 0.22), BOIS2, 0.06), boite(t, 0.5, 0.5, 0, 0 if s < 0 else t - 0.5, r * (t / 2 - 0.22), BOIS2, 0.06), boite(0.5, 0.5, t, r * (t / 2 - 0.22), 0 if s < 0 else t - 0.5, 0, BOIS2, 0.06)]
        return f
    modele('caisse', caisse(5))
    planches = lambda s: [boite(0.84, 8.9, 0.3, -3.05 + i * 0.87, 0, s * 3.35, NEUTRE if i % 2 else CLAIR, 0.05) for i in range(8)]
    cotes = [boite(0.3, 8.9, 0.84, s * 3.35, 0, -3.05 + i * 0.87, NEUTRE if i % 2 else CLAIR, 0.05) for i in range(8) for s in (-1, 1)]
    modele('cabine', [[plaque([(-4.3, 0), (0, 2.6), (4.3, 0), (4.3, 0.45), (0, 3.1), (-4.3, 0.45)], 8.4, CREME, place(0, 8.7, 0), 0.05)], boite(3.5, 6.6, 0.3, 0, 0, 3.6, CREME, 0.08), boite(4.1, 0.35, 0.5, 0, 6.6, 3.6, BOIS, 0.08),
                      [boite(0.32, 6.8, 0.5, s * 1.9, 0, 3.6, BOIS, 0.08) for s in (-1, 1)], [boite(2.4, 0.16, 0.1, 0, 3.6 + i * 0.4, 3.78, MIEL, 0.03, rx=-20) for i in range(5)], boule(0.3, 0.3, 0.3, 1.25, 3, 3.85, OR, 2),
                      [boite(0.4, 9, 0.4, x, 0, z, CREME, 0.08) for x in (-3.4, 3.4) for z in (-3.4, 3.4)], anneau(0.7, 0.2, 0, 7.8, 3.7, [CORAIL, BLANC] * 3, 18, 8, place(0, 7.85, 3.7, rx=90))],
           [planches(-1), planches(1), cotes, plaque([(-3.4, 0), (3.4, 0), (0, 2.1)], 6.8, NEUTRE, place(0, 8.85, 0))])
    modele('banc', [[boite(6, 0.22, 0.5, 0, 1.6, -0.7 + i * 0.6, BOIS, 0.07) for i in range(3)], [boite(6, 0.5, 0.2, 0, 2.3 + i * 0.62, 1.0 + i * 0.14, BOIS, 0.07, rx=12) for i in range(3)],
                    [tube([(s * 2.6, 0, -0.9), (s * 2.6, 1.5, -0.7), (s * 2.6, 1.5, 0.85), (s * 2.6, 4, 1.45)], 0.15, LAGON, 8) for s in (-1, 1)], [tube([(s * 2.6, 1.5, 0.7), (s * 2.6, 0, 1.1)], 0.15, LAGON, 8) for s in (-1, 1)]])
    fleurs = []
    alea = random.Random(7)
    for i in range(20):
        a, r = alea.uniform(0, 6.28), 1.9 * alea.random() ** 0.5
        x, z, h = r * math.cos(a), r * math.sin(a), alea.uniform(1.9, 2.8)
        c = (CORAIL, MIEL, ROSE, BLANC)[i % 4]
        fleurs += [tube([(x * 0.8, 1, z * 0.8), (x, h, z)], 0.05, FEUILLE, 4), [boule(0.34, 0.14, 0.24, x + math.cos(t) * 0.2, h, z + math.sin(t) * 0.2, c, 1, ry=-math.degrees(t)) for t in [k * 1.257 for k in range(5)]], boule(0.2, 0.2, 0.2, x, h + 0.04, z, OR, 1)]
    modele('jardiniere', [tour([(1.9, 0), (2.2, 0.15), (2.4, 1.2), (2.6, 1.3), (2.6, 1.6), (2.25, 1.6), (2.2, 1.3), (0, 1.3)], PIERRE, seg=28), [boule(1.7, 1.2, 1.7, x, 1.6, z, FEUILLE, 2, 0.4, i) for i, a, x, z in cercle(6, 1.2)], fleurs])
    modele('haie', [boite(10, 1.2, 2.6, 0, 0, 0, hexa('4c8a4c'), 0.2), [boule(3.4, 3.2, 3.4, -4 + (i % 4) * 2.65 + (i // 4 % 2) * 0.6, 1.4 + (i // 4) * 1.9, (i % 2 - 0.5) * 0.5, (FEUILLE, hexa('529450'), hexa('6aae5c'))[i % 3], 2, 0.55, i) for i in range(12)],
                    [boule(0.4, 0.4, 0.3, -4.5 + i * 1.3, 2 + (i * 5 % 7) * 0.7, s * 1.7, (ROSE, BLANC)[i % 2], 1) for i in range(8) for s in (-1, 1)]], portee=2.5)
    modele('rocher', [boule(5, 3.6, 4.4, 0, 1.0, 0, ROCHE, 3, 0.7, 1), boule(3, 2.3, 2.8, 2.6, 0.6, 0.8, hexa('a591a6'), 3, 0.7, 5), boule(2, 1.4, 2, -2.3, 0.4, 1.3, ROCHE, 2, 0.7, 9), [boule(0.6, 0.35, 0.6, x, 2.2, z, hexa('d8cfd2'), 1) for x, z in ((0.6, -1.3), (-0.5, -1.5), (1.2, -1))]], lisse=28)
    etoile = [(math.cos(math.pi / 2 + i * math.pi / 5) * (0.9 if i % 2 == 0 else 0.4), math.sin(math.pi / 2 + i * math.pi / 5) * (0.9 if i % 2 == 0 else 0.4)) for i in range(10)]
    modele('coquillages', [plaque(etoile, 0.25, CORAIL, place(0, 0.15, 0, rx=-90), 0.08), tour([(0.4, 0), (0.45, 0.15), (0.3, 0.3), (0.32, 0.4), (0.18, 0.55), (0.2, 0.62), (0.02, 0.95)], ROSE, seg=12, m=place(1.8, 0.35, 0.8, rz=75, ry=20)), boule(0.9, 0.35, 0.8, -1.5, 0.12, 1.2, CREME, 2), boule(0.6, 0.35, 0.5, 0.7, 0.1, -1.6, PIERRE, 2), boule(0.4, 0.3, 0.5, 1.1, 0.1, -1.9, ROCHE, 2)], portee=1)
    coque = []
    for r, y, k in ((0, 0.0, 0), (0.9, 0.05, 1), (1.6, 0.6, 1), (2.0, 1.6, 1), (1.75, 1.6, 1), (1.4, 0.75, 1), (0, 0.5, 0)):
        coque.append((r, y))
    b = tour(coque, CREME, seg=28)
    for v in b.bm.verts:
        z = v.co.z
        v.co.z = z * 2.1 + (0.9 * abs(z / 2) ** 2 * (1 if z < 0 else 0)) * -1
        v.co.y += 0.35 * abs(z / 2) ** 3
    modele('barque', [b, [boite(3.0, 0.18, 0.8, 0, 1.2, z, BOIS, 0.05) for z in (-1.6, 0.4, 2.2)], tube([(-3.4, 1.4, 1.5), (0.8, 1.9, 0.4), (1.2, 1.95, 0.3)], 0.09, BOIS, 6), boite(0.12, 0.5, 1.2, -3.6, 1.1, 1.55, BOIS, 0.05, ry=75), anneau(0.5, 0.15, 0.4, 0.9, 1.2, [CORAIL, BLANC] * 2, 16, 8)], sol=None)
    modele('mouette', [boule(0.9, 0.85, 1.6, 0, 0.95, 0, BLANC, 3, rx=-14), boule(0.7, 0.68, 0.7, 0, 1.65, -0.6, BLANC, 3), tour([(0.15, 0), (0.12, 0.25), (0.02, 0.5)], hexa('f39a3c'), seg=8, m=place(0, 1.6, -0.9, rx=-90)),
                       [boule(0.22, 0.6, 1.5, s * 0.45, 1.0, 0.15, METAL, 2, rx=-18) for s in (-1, 1)], [boule(0.13, 0.13, 0.1, s * 0.24, 1.75, -0.86, ENCRE, 1) for s in (-1, 1)], [tube([(s * 0.2, 0.6, 0), (s * 0.2, 0.05, 0), (s * 0.2, 0.03, -0.25)], 0.05, hexa('f39a3c'), 5) for s in (-1, 1)], boule(0.4, 0.15, 0.7, 0, 0.95, 0.95, ENCRE, 1)], portee=1, sol=None)


# ------------------------------------------------------------------ bâtiments
def tuiles(l, p, y, z, c1, c2):
    """Toit à une pente légère, rangs de tuiles arrondies."""
    n = int(l / 1.3)
    return [[cyl(0.62, p, 0, 0, 0, (c1, c2)[i % 2], 8, 0.05, place(-l / 2 + (i + 0.5) * l / n, y, z - p / 2, rx=90))] for i in range(n)]


def echoppe(nom, l, c, deco):
    c2 = tuple(min(1, v * 1.08) for v in c)
    n = int(l / 1.25)
    f = [
        [boite(l, 0.3, 1.15, 0, 0, -5.4 + i * 1.2, (BOIS, hexa('b88152'))[i % 2], 0.04) for i in range(10)],
        [boite(l / n * 0.97, 11, 0.5, -l / 2 + (i + 0.5) * l / n, 0, -6.1, (c, c2)[i % 2], 0.06) for i in range(n)],
        [[boite(0.6, 11, 1.16, s * l / 2, 0, -5.4 + i * 1.2, (c, c2)[i % 2], 0.06) for i in range(10)] for s in (-1, 1)],
        [boite(0.9, 11.2, 0.9, s * l / 2, 0, 5.8, CREME, 0.12) for s in (-1, 1)],
        boite(l + 2, 0.7, 14, 0, 11, 0, CREME, 0.15), [boite(l + 2, 1.1, 0.5, 0, 11.6, z, CREME, 0.12) for z in (-6.7,)], [boite(0.5, 1.1, 13, s * (l / 2 + 0.7), 11.6, 0, CREME, 0.12) for s in (-1, 1)],
        # comptoir
        boite(l - 7.2, 2.6, 1.7, -2, 0.3, 3, BOIS2, 0.08), boite(l - 6.6, 0.35, 2.3, -2, 2.95, 3, BOIS, 0.1),
        [boite(1.5, 1.7, 0.15, -2 - (l - 8.5) / 2 + 0.6 + i * 2, 0.8, 3.9, c, 0.06) for i in range(int((l - 7.5) / 2))],
        # étagères du fond
        [boite(l - 5, 0.25, 1.4, 0, y, -5.2, BOIS, 0.05) for y in (5, 7.6)],
        [boite(0.8, 1.2 + (i % 3) * 0.3, 0.8, -l / 2 + 3.4 + i * 1.35, 5.25 + 2.6 * (i % 2), -5.2, (CORAIL, LAGON, MIEL, CREME)[i % 4], 0.15, 2) for i in range(int((l - 6) / 1.35))],
        # cadre d'enseigne
        boite(l - 1.4, 0.35, 0.9, 0, 11.75, 6.3, BOIS2, 0.08), boite(l - 1.4, 0.35, 0.9, 0, 15, 6.3, BOIS2, 0.08), [boite(0.4, 3.4, 0.9, s * (l / 2 - 0.85), 11.8, 6.3, BOIS2, 0.08) for s in (-1, 1)],
    ]
    n = int(l / 2)
    for i in range(n):
        x, w, cc = -l / 2 + (i + 0.5) * l / n, l / n, (c, CREME)[i % 2]
        f.append(boite(w, 0.18, 4.4, x, 9.9, 8.2, cc, 0.04, rx=22))
        f.append(cyl(w / 2, 0.16, 0, 0, 0, cc, 14, 0.03, place(x, 9.15, 10.15, rx=90)))
    modele(nom, [f, deco], portee=4, force=0.6)


def batiments():
    X = 0
    echoppe('glacier', 22, hexa('f0a0b0'), [
        tour([(0.1, 12), (1.75, 17.2), (2.0, 17.3), (2.0, 17.8), (0, 17.8)], hexa('dc9f58'), 0, 0, 0, 24), boule(4.6, 4.2, 4.6, 0, 18.8, 0, ROSE, 3, 0.1, 1), boule(3.8, 3.5, 3.8, 0, 21.2, 0, MENTHE, 3, 0.1, 4), boule(3, 2.8, 3, 0, 23.3, 0, CREME, 3, 0.1, 6), boule(1.1, 1.1, 1.1, 0, 25, 0, CORAIL, 3),
        [boite(0.6, 6, 0.6, s * 1.6, 11.5, 0, BOIS2, 0.1) for s in (-1, 1)]])
    echoppe('cafe', 26, hexa('f0b850'), [
        tour([(1.6, 11.8), (1.8, 12.1), (1.7, 12.3), (2.8, 13.4), (3.3, 15), (3.4, 16.6), (3.1, 16.6), (2.9, 15.4), (0, 15.3)], CREME, 0, 0, -1, 30), cyl(2.95, 0.1, 0, 15.9, -1, BOIS2, 30, 0.02), cyl(4, 0.35, 0, 11.65, -1, CORAIL, 30),
        anneau(1.1, 0.32, 0, 0, 0, [CREME], 20, 8, place(4.0, 14.6, -1, rx=90)),
        [tube([(x, 17, -1), (x + 0.6, 18.2, -1), (x - 0.5, 19.4, -1), (x + 0.3, 20.8, -1)], [0.3, 0.32, 0.25, 0.1], BLANC, 8) for x in (-1.1, 0.9)]])
    echoppe('poissonnerie', 28, hexa('46a4aa'), [
        boule(9.5, 4.6, 2.6, 0, 15, 0, hexa('6bb8d8'), 4), boule(6.5, 2.2, 2.3, -0.8, 13.9, 0, CREME, 3), plaque([(0, 0), (2.8, 2.3), (2.1, 0), (2.8, -2.3)], 0.6, hexa('4a94c0'), place(4.2, 15, 0), 0.12),
        plaque([(-2, 0), (1.8, 0), (1, 1.6), (-0.8, 1.9)], 0.5, hexa('4a94c0'), place(0.2, 16.9, 0), 0.1), [boule(1.2, 1.2, 0.5, -3, 15.6, s * 1.05, BLANC, 3) for s in (-1, 1)], [boule(0.6, 0.6, 0.3, -3.05, 15.6, s * 1.3, ENCRE, 2) for s in (-1, 1)],
        [boule(1.3, 1.3, 0.3, 0.2 + (i % 3) * 1.25, 14.9 + (i // 3) * 0.9, s * 1.12 * (1 - (i % 3) * 0.08), hexa('8fd0e4'), 2) for i in range(6) for s in (-1, 1)], [cyl(0.25, 2.5, x, 11.6, 0, METAL, 10) for x in (-2, 2)]])

    # musée (origine : centre au sol, 48 x 32)
    f = [boite(50, 0.35, 34, 0, 0, 0, hexa('d9ccd2'), 0.08)]
    f += [boite(3.9, 0.08, 3.9, -21.5 + i * 4.3, 0.33, -12.5 + j * 4.3, (hexa('b98f9c'), hexa('f0e4e0'))[(i + j) % 2], 0.02) for i in range(11) for j in range(7)]
    def mur(x0, z0, x1, z1, h=14, y=0):
        L = max(abs(x1 - x0), abs(z1 - z0)); long_x = abs(x1 - x0) > abs(z1 - z0)
        cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
        d = (L, h, 1) if long_x else (1, h, L)
        e = (L + 0.1, 1.1, 1.5) if long_x else (1.5, 1.1, L + 0.1)
        r = [boite(*d, cx, y, cz, MUR, 0.05)]
        if y == 0:
            r.append(boite(*e, cx, 0.3, cz, LAGON, 0.12))
        return r + [boite(e[0], 0.7, e[2], cx, y + h - 0.9, cz, CREME, 0.12)]
    f += [mur(-24.5, -16, 24.5, -16), mur(-24, -16, -24, 16), mur(24, -16, 24, 16), mur(-24.2, 16, -5.8, 16), mur(5.8, 16, 24.2, 16), mur(-6, 16, 6, 16, 4, 10)]
    f += [boite(52, 0.8, 35.5, 0, 14, 0, CREME, 0.15), [boite(50 - i * 5, 1.0, 33.5 - i * 5, 0, 14.8 + i * 0.95, 0, (LAGON, hexa('3fa6ac'))[i % 2], 0.2) for i in range(5)]]
    for i in range(6):
        x = -20 + i * 8
        f.append(tour([(1.5, 0), (1.5, 0.5), (1.15, 0.8), (0.95, 1.1), (1.0, 6), (0.84, 12.4), (1.05, 12.7), (1.5, 13.3), (1.5, 14)], CREME, x, 0, 19, 16))
        f += [boite(0.16, 11.2, 0.16, x + math.cos(a) * 0.92, 1.2, 19 + math.sin(a) * 0.92, BLANC, 0.03) for a in [k * math.pi / 4 for k in range(8)]]
    f += [boite(48, 1.2, 5, 0, 14, 18.5, CREME, 0.15), [boite(50 - i, 0.3 * (3 - i), 1.4, 0, 0, 21.5 + i * 1.0, PIERRE, 0.06) for i in range(3)],
          plaque([(-14.5, 0), (14.5, 0), (0, 6.8)], 1.6, MUR, place(0, 18.3, 19.6), 0.15), [boite(16.4, 0.8, 2.2, s * 7.3, 21.4, 19.6, CREME, 0.12, rz=-s * 25.1) for s in (-1, 1)],
          boite(28, 0.5, 1.8, 0, 14.9, 20.3, OR, 0.1), boite(28, 0.5, 1.8, 0, 18.2, 20.3, OR, 0.1),
          # coquille Saint-Jacques du fronton
          [tube([(0, 19.2, 20.6), (math.sin(a) * 2.1, 19.2 + math.cos(a) * 2.7, 20.6)], [0.14, 0.5], ROSE, 8) for a in [(-1 + k / 3) * 0.95 for k in range(7)]]]
    # salle : tableaux, socles, coquillages
    for i, c in enumerate((CORAIL, MIEL, FEUILLE)):
        x = 4 + i * 6
        f += [tour([(1.6, 0.3), (1.6, 0.8), (1.2, 1), (1.2, 2.6), (1.5, 2.9), (1.5, 3.3), (0, 3.3)], CREME, x, 0, -9, 20), tour([(0.2, 0), (0.9, 0.3), (1.0, 0.8), (0.7, 1.15), (0.75, 1.4), (0.45, 1.7), (0.5, 1.9), (0.02, 2.7)], c, x, 3.3, -9, 16),
              boite(4, 3.4, 0.3, x, 6, -15.3, OR, 0.12), boite(3.3, 2.7, 0.35, x, 6.35, -15.25, (LAGON, ROSE, hexa('6bb8d8'))[i], 0.05), boule(1.2, 1.2, 0.3, x + 0.6, 8.2, -15.1, MIEL, 2), boite(3.3, 0.9, 0.42, x, 6.35, -15.25, (ENCRE, LAGON, SABLE)[i], 0.05)]
    # réserve blindée
    f += [boite(14, 14, 1, -17, 0, -2, METAL, 0.08), [boite(1, 14, 4, -10, 0, z, METAL, 0.08) for z in (-14, -4)], boite(1, 6, 6, -10, 8, -9, METAL, 0.08), [boule(0.35, 0.35, 0.35, -9.45, y, z, OR, 1) for y in (1.5, 4, 6.5, 9) for z in (-12.6, -5.4)],
          tour([(1.7, 0.3), (1.7, 0.8), (1.3, 1), (1.3, 2.6), (1.6, 2.9), (1.6, 3.3), (0, 3.3)], CREME, -18, 0, -9, 20), boite(2, 0.18, 2, -18, 3.2, -9, hexa('a03a56'), 0.08, 2)]
    f += [boite(1.6, 3, 0.6, 19, 3, 15.2, METAL, 0.12), boite(0.9, 1.6, 0.3, 19, 3.6, 14.85, ENCRE, 0.05), tube([(19, 4.3, 14.8), (19, 5.6, 13.9)], 0.13, METAL, 8), boule(0.7, 0.7, 0.7, 19, 5.8, 13.8, CORAIL, 2)]
    modele('musee', f, portee=5, force=0.6)

    # phare
    f = [tour([(9.2, 0), (8.6, 0.6), (7.2, 1.0), (7.0, 1.2)], PIERRE, seg=36)]
    for i in range(5):
        f.append(tour([(7 , i * 8 + (1 if i == 0 else 0)), (7, i * 8 + 8)], (CREME, CORAIL)[i % 2], seg=36, ouvert=True))
        f.append(tour([(7.0, i * 8 + 7.7), (7.25, i * 8 + 7.8), (7.25, i * 8 + 8), (7, i * 8 + 8)], CREME, seg=36, ouvert=True))
    for i in range(1, 41):
        m = place(0, 0, 0, ry=i * 18)
        f.append(boite(4.8, 0.42, 3.7, 9.1, i - 0.42, 0, (BOIS, hexa('b88152'))[i % 2], 0.08).bouger(m))
        f.append(boite(4.2, 0.5, 0.4, 8.9, i - 0.9, 0, BOIS2, 0.05).bouger(m))
        f.append(cyl(0.12, 2.6, 11.2, i, 0, LAGON, 6, 0.02).bouger(m))
    pts = [(11.2 * math.cos(-rad(i * 18)), i + 2.6, 11.2 * math.sin(-rad(i * 18))) for i in range(1, 41)]
    f.append(tube(pts, 0.16, LAGON, 6))
    for y, a in ((6, 200), (15, 20), (24, 120), (33, 300)):
        m = place(0, 0, 0, ry=a)
        f += [boite(0.5, 3.2, 2.2, 7, y, 0, CREME, 0.15).bouger(m), boite(0.6, 2.6, 1.6, 7.02, y + 0.3, 0, hexa('6bb8d8'), 0.1).bouger(m), boite(0.7, 2.6, 0.18, 7.03, y + 0.3, 0, CREME, 0.03).bouger(m)]
    f.append(cyl(6.95, 0.3, 0, 39.75, 0, BOIS, 36, 0.03))
    f += [boite(0.5, 6, 3.6, 7.1, 1, 0, BOIS2, 0.15).bouger(place(ry=130)), [cyl(0.3, 9, x, 40, z, LAGON, 10) for _, a, x, z in cercle(4, 6, a0=math.pi / 4)],
          tour([(7.6, 49), (7.6, 49.5), (7.0, 50), (5.2, 52.5), (2.6, 54), (0.7, 54.6), (0.5, 55.4), (0, 55.6)], LAGON, seg=32), boule(1.3, 1.3, 1.3, 0, 56, 0, OR, 3), tube([(0, 56, 0), (0, 59, 0)], [0.12, 0.04], METAL, 6),
          tour([(1.8, 40), (1.8, 40.4), (1.2, 40.7), (1.2, 41.2), (1.5, 41.5), (0, 41.5)], METAL, seg=20)]
    modele('phare', f, portee=4, force=0.6)

    # kiosque à musique
    f = [tour([(11.6, 0), (11.6, 0.4), (11, 0.45), (11, 1), (0, 1)], CREME, seg=32)]
    for i, a, x, z in cercle(8, 9.5, a0=math.pi / 8):
        f.append(tour([(0.6, 1), (0.6, 1.4), (0.3, 1.7), (0.26, 9.4), (0.45, 9.7), (0.45, 11)], CORAIL, x, 0, z, 12))
        x2, z2 = 9.5 * math.cos(a + math.pi / 4), 9.5 * math.sin(a + math.pi / 4)
        f.append(tube([(x, 9.8, z), ((x + x2) / 2, 10.6, (z + z2) / 2), (x2, 9.8, z2)], 0.14, OR, 6))
    n = 16
    for i in range(n):
        bm = bmesh.new()
        prof = [(12.2, 10.6), (12.2, 11.2), (9, 13), (5, 14.6), (2.4, 16.6), (0.9, 18)]
        ar = [[bm.verts.new((r * math.cos(2 * math.pi * k / n), h, r * math.sin(2 * math.pi * k / n))) for r, h in prof] for k in (i, i + 1)]
        for k in range(5):
            bm.faces.new((ar[0][k], ar[0][k + 1], ar[1][k + 1], ar[1][k]))
        f.append(Forme(bm, (CORAIL, CREME)[i % 2]))
    f += [tour([(0, 10.7), (12.1, 10.7)], CREME, seg=32), boule(2.1, 2.1, 2.1, 0, 18.7, 0, OR, 3)]
    modele('kiosque', f, portee=4)

    # fontaine : un hippocampe stylisé au sommet
    f = [tour([(8.4, 0), (8.4, 0.4), (7.8, 0.6), (7.8, 1.5), (8.3, 1.75), (8.3, 2.1), (7.1, 2.1), (7.0, 0.5), (0, 0.5)], PIERRE, seg=40), cyl(7.05, 0.25, 0, 1.55, 0, hexa('6ec4d6'), 40, 0.02),
         tour([(1.8, 1.5), (1.6, 2.2), (0.9, 2.8), (0.8, 4.4), (1.2, 5.2), (3.4, 6.2), (3.6, 6.8), (3.2, 6.8), (1, 6.2), (0, 6.2)], PIERRE, seg=28), cyl(3.1, 0.12, 0, 6.5, 0, hexa('6ec4d6'), 28, 0.01),
         tube([(0.2, 6.6, 0.5), (0.9, 6.7, 0), (0.9, 7.4, -0.1), (0.2, 7.9, 0), (0, 8.8, 0.3), (0.05, 10, 0.4), (0, 11, 0), (0, 11.4, -0.4)], [0.15, 0.25, 0.35, 0.5, 0.75, 0.75, 0.55, 0.5], LAGON, 12),
         tube([(0, 11.35, -0.5), (0, 11.1, -1.7)], [0.36, 0.2], LAGON, 10), [boule(0.3, 0.5, 0.55, 0, 8.6 + i * 0.5, 1.0 + (0.12 if i in (1, 2, 3) else 0) - (i == 5) * 0.3, OR, 1) for i in range(6)], [boule(0.26, 0.26, 0.26, s * 0.42, 11.55, -0.6, OR, 2) for s in (-1, 1)],
         [tube([(x * 0.45, 6.5, z * 0.45), (x * 0.7, 6.3, z * 0.7), (x * 0.82, 4.4, z * 0.82), (x * 0.86, 1.8, z * 0.86)], [0.16, 0.18, 0.14, 0.2], hexa('b7e6ee'), 6) for _, a, x, z in cercle(8, 7)]]
    modele('fontaine', f, portee=4)

    # bocal, structure seule (le verre reste transparent dans Roblox)
    modele('bocal', [tour([(7.4, 0), (7.4, 0.5), (7, 0.7), (6.8, 1), (0, 1)], METAL, seg=36), anneau(6.4, 0.3, 0, 1.1, 0, [LAGON], 36, 8), anneau(6.4, 0.3, 0, 12.9, 0, [LAGON], 36, 8), tour([(6.9, 13), (6.9, 13.8), (6, 14.2), (1.2, 14.5), (1.2, 15.1), (1.7, 15.4), (1.7, 15.9), (0, 16)], CORAIL, seg=36),
                     [boule(1.0, 0.6, 1.0, x, 1.1, z, (SABLE, ROCHE, PIERRE)[i % 3], 2, 0.4, i) for i, a, x, z in cercle(9, 4.8)], [tube([(x, 1, z), (x + 0.3, 2.3, z), (x - 0.2, 3.6, z + 0.2), (x + 0.2, 4.8, z)], [0.2, 0.18, 0.14, 0.05], FEUILLE, 6) for x, z in ((4, 2), (4.4, 1.4), (-4, 2.4), (-3.6, -3))],
                     boite(1.7, 3.2, 1.7, 9, 0, 5, LAGON, 0.2, 2), boite(2.1, 0.35, 2.1, 9, 3.1, 5, METAL, 0.12), cyl(0.6, 0.35, 9, 3.4, 5, CORAIL, 20, 0.12)])

    # jetée (origine : x centre, z = 40) et grande roue
    f = []
    for i in range(60):
        f.append(boite(18 + (i * 7 % 3) * 0.25, 0.7, 1.4, 0, -0.7, 0.75 + i * 1.5, (BOIS, hexa('b88152'), hexa('c99767'))[i * 5 % 3], 0.06))
    f += [boite(0.7, 0.8, 90, x, -1.6, 45, BOIS2, 0) for x in (-7, 0, 7)]
    for i in range(6):
        for s in (-1, 1):
            z = 8 + i * 15
            f += [tour([(0.8, -13), (0.7, 1.9), (0.85, 2), (0.85, 2.5), (0.5, 2.8), (0, 2.8)], BOIS2, s * 8, 0, z, 12), anneau(0.72, 0.13, s * 8, 1.4, z, [CREME], 12, 6)]
            if i < 5:
                f.append(tube([(s * 8, 1.7, z + t * 15 / 6) if t in (0, 6) else (s * 8, 1.7 - 0.85 * math.sin(math.pi * t / 6), z + t * 2.5) for t in range(7)], 0.14, CREME, 6))
    modele('jetee', f, portee=3)
    f = []
    for s in (-0.9, 0.9):
        f.append(anneau(14, 0.32, 0, 0, 0, [CREME], 48, 8, place(s, 0, 0, rz=90)))
        f.append(anneau(9.5, 0.18, 0, 0, 0, [CORAIL], 40, 6, place(s, 0, 0, rz=90)))
        f += [tube([(s, 0, 0), (s, 14 * math.cos(a), 14 * math.sin(a))], 0.17, LAGON, 6) for a in [k * math.pi / 8 for k in range(16)]]
    f += [tube([(-0.9, 14 * math.cos(a), 14 * math.sin(a)), (0.9, 14 * math.cos(a), 14 * math.sin(a))], 0.2, OR, 6) for a in [k * math.pi / 8 for k in range(16)]]
    f.append(cyl(1.3, 2.8, 0, 0, 0, OR, 20, 0.2, place(1.4, 0, 0, rz=90)))
    modele('roue', f, sol=None)
    modele('roue_pied', [[tube([(s * 2.0, 0, 0), (s * 2.0, -17, t * 6)], [0.45, 0.6], LAGON, 10) for s in (-1, 1) for t in (-1, 1)], [tube([(s * 2, -9, -3.2), (s * 2, -9, 3.2)], 0.25, LAGON, 8) for s in (-1, 1)], tube([(-2.3, 0, 0), (2.3, 0, 0)], 0.5, METAL, 12)], sol=None)
    modele('nacelle', [tube([(0, 0, -1), (0, -1.5, -1.3)], 0.09, METAL, 6), tube([(0, 0, 1), (0, -1.5, 1.3)], 0.09, METAL, 6), tour([(1.75, -1.5), (1.75, -1.3), (0.9, -0.7), (0, -0.55)], CREME, seg=16), [cyl(0.08, 1.4, x, -2.7, z, METAL, 6, 0.01) for x in (-1.1, 1.1) for z in (-1.1, 1.1)], boite(2, 0.3, 1.8, 0, -3.3, 0, BOIS, 0.08)],
           [tour([(0.5, -4.3), (1.2, -4.1), (1.6, -3.4), (1.65, -2.6), (1.45, -2.6), (1.3, -3.6), (0, -3.6)], NEUTRE, seg=16)], sol=None)
    modele('artifice', [boite(5, 1.5, 3, 0, 0, 0, BOIS2, 0.12), boite(5.3, 0.3, 3.3, 0, 1.35, 0, BOIS, 0.08), boite(3.6, 0.8, 0.12, 0, 0.35, -1.52, MIEL, 0.03),
                        [[cyl(0.48, 2.3, x, 1.6, 0, c, 16, 0.05), [cyl(0.5, 0.2, x, y, 0, CREME, 16, 0.03) for y in (2.2, 3.0)], tour([(0.6, 3.9), (0.02, 5)], c2, x, 0, 0, 16), tube([(x, 1.7, 0.45), (x + 0.2, 1.75, 1.0), (0, 1.8, 1.35)], 0.05, CREME, 5)] for x, c, c2 in ((-1.5, CORAIL, MIEL), (0, MIEL, LAGON), (1.5, LAGON, CORAIL))]])

    # repaire : arche de roches, corail et trésor (origine au centre, ouvert vers +x)
    f = []
    for i in range(9):
        a = rad(70 + i * 27.5)
        d = 8.4 + (i % 3) * 1.6
        f += [boule(d, d * 1.05, d, math.cos(a) * 12, 2.6, math.sin(a) * 12, (ROCHE, hexa('a18ba3'), hexa('857189'))[i % 3], 3, 0.55, i),
              boule(3, 2.4, 3, math.cos(a + 0.2) * 15.6, 0.9, math.sin(a + 0.2) * 15.6, hexa('a591a6'), 2, 0.6, i + 20)]
        x, z = math.cos(a) * 11.2, math.sin(a) * 11.2
        if i % 2 == 0:
            for k in range(5):
                t = k * 1.257
                f.append(tube([(x, 6.6, z), (x + math.cos(t) * 0.6, 8, z + math.sin(t) * 0.6), (x + math.cos(t) * 1.3, 9.3 + (k % 2) * 0.7, z + math.sin(t) * 1.3)], [0.4, 0.3, 0.24], (CORAIL, ROSE, MIEL)[(i // 2) % 3], 8))
    for k in range(5):
        f.append(anneau(9.2 - k * 1.8, 0.16, 0, 0.12, 0, [(LAGON, CREME, CORAIL)[k % 3]], 40, 6))
    f.append(cyl(9.1, 0.2, 0, 0, 0, hexa('58b0b0'), 40, 0.05))
    alea = random.Random(3)
    for i in range(46):
        t = alea.random() ** 0.6
        a = alea.uniform(0, 6.28)
        d = alea.uniform(0.45, 0.85)
        f.append(boule(d, d, d, -5.6 + math.cos(a) * 2.1 * t, 0.3 + (1 - t) * 1.6, math.sin(a) * 2.1 * t, (hexa('fdf0f4'), hexa('f6dfe8'), OR)[i % 3], 2))
    f += [boite(3, 1.5, 2, -4.6, 0.2, 4.6, BOIS, 0.15, ry=35), boite(3.1, 0.35, 0.3, -4.6, 0.9, 4.6, OR, 0.06, ry=35), boite(3, 0.5, 2, -5.5, 2.0, 5.2, BOIS2, 0.2, rx=-60, ry=35)]
    modele('repaire', f, portee=4, force=0.6)


def tout():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    poulpe(); robot(); butin(); mobilier(); batiments()


if __name__ == '__main__':
    import json
    tout()
    sortie = sys.argv[1]
    os.makedirs(sortie, exist_ok=True)
    ici = os.path.dirname(os.path.abspath(__file__))
    dest = os.path.join(ici, '..', 'src', 'modeles')
    shutil.rmtree(dest, ignore_errors=True)
    total = 0
    for nom, objets in MODELES.items():
        lignes = []
        n = k = 0
        os.makedirs(os.path.join(dest, nom))
        for o, teinte in objets:
            d, t = exporter(o)
            n += t
            noms = []
            for i in range(0, len(d), 150000):
                k += 1
                noms.append(f'require(script.P{k})')
                open(os.path.join(dest, nom, f'P{k}.luau'), 'w').write('return "%s"\n' % d[i:i + 150000])
            lignes.append('\t{ teinte = %s, donnees = %s },\n' % (str(teinte).lower(), ' .. '.join(noms)))
        source = '-- Généré par blender/modeles.py : ne pas modifier à la main.\nreturn {\n' + ''.join(lignes) + '}\n'
        open(os.path.join(dest, nom, 'init.luau'), 'w').write(source)
        total += n
        print(f'{nom:18s} {n:6d} triangles')
    print('TOTAL', len(MODELES), 'modèles', total, 'triangles')
    # rangés en grille pour l'ouverture dans Blender
    x = y = ligne = 0
    for objets in MODELES.values():
        l = max(o.dimensions.x for o, _ in objets) + 4
        if x + l > 160:
            x, y, ligne = 0, y - ligne - 6, 0
        for o, _ in objets:
            o.location = (x + l / 2, y, 0)
        ligne = max(ligne, max(o.dimensions.y for o, _ in objets))
        x += l
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(os.path.join(sortie, 'modeles.blend')), compress=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(sortie, 'modeles.glb'))
