"""Build editable Blender models and export evaluated geometry for Hard Shoulder FM.

Run through ./models.sh. All author's points are in game space. Blender
collections are display racks only, so an asset's rack position never changes
its in-game origin. Moving parts keep independent pivots.
"""
import argparse
from collections import defaultdict
from pathlib import Path
import runpy
import struct
import sys
import re
from math import cos, sin, tau, isfinite
import bpy
from mathutils import Vector

MATERIALS = "matte road field water window auto lamp tail paint leaf metal rubber roof office beacon trim contact mark glow sign gravel stone grass sand police lit screen".split()
COLORS = {
    "fixed": 0,
    "paint": 0xef492d, "paintDark": 0xa72517, "paintLight": 0xff805b,
    "skin": 0xae7150, "hair": 0x392b29, "coat": 0xf7a426,
    "trousers": 0x233745, "wall": 0xcabf9c, "stone": 0xb09876,
    "door": 0x1a544b, "slate": 0x344754, "trim": 0xf4efe2, "accent": 0xf4a12c
}

def blender(p):
    x, y, z = p
    if not all(isfinite(v) and abs(v) < 4000 for v in p):
        raise ValueError(f"invalid vertex {p}")
    return Vector((x, -z, y))

def game(v):
    return (v.x, v.z, -v.y)

def name32(s):
    b = s.encode("ascii")
    if not re.fullmatch(r"[A-Za-z0-9_./-]{1,31}", s):
        raise ValueError(f"bad asset or part name {s}")
    return b.ljust(32, b'\0')

def srgb(c):
    def lin(x):
        s = x / 255
        return s / 12.92 if s <= 0.04045 else ((s + 0.055) / 1.055) ** 2.4
    return tuple(lin((c >> j) & 255) for j in (16, 8, 0)) + (1.0,)

def studio_material(colour, material):
    if material not in MATERIALS:
        raise ValueError(f"unknown renderer material {material}")
    slot = colour if isinstance(colour, str) else "fixed"
    code = COLORS[colour] if isinstance(colour, str) else colour
    if not isinstance(code, int) or code < 0 or code > 0xffffff:
        raise ValueError(f"invalid tint {code}")
    name = f"{material} · {slot if slot != 'fixed' else f'#{code:06X}'}"
    mat = bpy.data.materials.get(name)
    if mat is None:
        mat = bpy.data.materials.new(name)
        mat.diffuse_color = srgb(code)
        mat.metallic = 0.8 if material == "metal" else 0.31 if material == "auto" else 0
        mat.roughness = 0.14 if material in ("window", "auto", "metal") else 0.72
        mat["btt_material"] = material
        mat["btt_colour"] = slot
        mat["btt_srgb"] = code
    return mat

class Atelier:
    def __init__(self):
        self.assets = {}
        self.pivots = {}
        self.objects = {}
        self.index = {}

    def asset(self, name, lod):
        name32(name)
        assert lod in (0, 1, 2), (name, lod)
        self.key = (name, lod)
        if self.key in self.assets:
            raise ValueError(f"model repeated {self.key}")
        self.assets[self.key] = {}
        self.index.setdefault(name, len(self.index))
        self.part("body", (0, 0, 0))

    def part(self, name, pivot=(0,0,0)):
        name32(name)
        self.current = (self.key, name)
        coord = blender(pivot)
        if self.current in self.pivots and (self.pivots[self.current] - coord).length > 0.0001:
            raise ValueError(f"conflicting origins for {self.current}")
        self.pivots[self.current] = coord

    def mesh(self, verts, faces, colour, material="matte", bevel=0.0):
        key = (self.current, float(bevel))
        points, polygons, surfaces = self.objects.setdefault(key, ([], [], []))
        start = len(points)
        points.extend(tuple(blender(v) - self.pivots[self.current]) for v in verts)
        n = len(points) - start
        for f in faces:
            if len(f) < 3 or min(f) < 0 or max(f) >= n:
                raise ValueError(f"{self.current} invalid polygon {f} for {n} vertices")
            polygons.append(tuple(start + i for i in f))
            surfaces.append((colour, material))

    def face(self, points, colour, material="matte"):
        pts = list(points)
        self.mesh(pts, [range(len(pts))], colour, material)

    def _block(self, c, x, y, z, colour, material, bevel):
        verts = [c + x*i + y*j + z*k for k in (-1,1) for j in (-1,1) for i in (-1,1)]
        faces = [(0,2,3,1), (4,5,7,6), (0,4,6,2), (1,3,7,5), (2,6,7,3), (0,1,5,4)]
        self.mesh(verts, faces, colour, material, bevel)

    def box(self, center, size, colour, material="matte", bevel=0.0):
        x,y,z = (abs(k) / 2 for k in size)
        self._block(Vector(center), Vector((x,0,0)), Vector((0,y,0)), Vector((0,0,z)),
                    colour, material, bevel)

    def beam(self, start, end, width, colour, material="matte", depth=None):
        a,b = Vector(start), Vector(end)
        u = (b - a).normalized()
        axis = Vector((0,1,0) if abs(u.y) < 0.99 else (0,0,1))
        x = axis.cross(u).normalized()
        y = u.cross(x)
        self._block((a+b)/2, x*width/2, y*(depth if depth is not None else width)/2,
                    (b-a)/2, colour, material, 0.0)

    def tube(self, start, end, radius, colour, material="matte", sides=10, top=None, cap=True):
        a,b = Vector(start), Vector(end)
        u = (b - a).normalized()
        axis = Vector((0,1,0) if abs(u.y) < 0.99 else (0,0,1))
        x = axis.cross(u).normalized()
        y = u.cross(x)
        ring = [x*cos(tau*i/sides)+y*sin(tau*i/sides) for i in range(sides)]
        top = radius if top is None else top
        verts = [a+d*radius for d in ring]
        if top < 1e-6:
            verts.append(b)
            faces = [(i, (i+1)%sides, sides) for i in range(sides)]
        else:
            verts.extend(b+d*top for d in ring)
            faces = [(i,(i+1)%sides,sides+(i+1)%sides,sides+i) for i in range(sides)]
            if cap:
                faces.append(tuple(range(sides,2*sides)))
        if cap:
            faces.append(tuple(reversed(range(sides))))
        self.mesh(verts, faces, colour, material)

    def realise(self):
        scene = bpy.context.scene
        scene.unit_settings.system = "METRIC"
        scene.unit_settings.scale_length = 1
        scene.render.engine = 'BLENDER_WORKBENCH'
        scene.display.shading.color_type = "MATERIAL"
        scene.display.shading.show_cavity = True
        shelves = {}
        for key in self.assets:
            name, lod = key
            coll = bpy.data.collections.new(f"{name} · detail {lod}")
            scene.collection.children.link(coll)
            shelves[key] = coll
            root = bpy.data.objects.new(f"{name} L{lod}", None)
            root.empty_display_type = 'PLAIN_AXES'
            root.empty_display_size = 0.3
            root['btt_asset'] = name
            root['btt_lod'] = lod
            root.location = (self.index[name]*self.spacing(), lod*max(12, self.spacing()*1.7), 0)
            coll.objects.link(root)
            self.assets[key] = root
        part_objs = {}
        for ((key,part),bevel),(verts,faces,surfaces) in self.objects.items():
            coll = shelves[key]
            k = (key,part)
            if k not in part_objs:
                joint = bpy.data.objects.new(f"{key[0]} {key[1]} · {part}", None)
                joint.empty_display_size = 0.12
                joint.empty_display_type = 'PLAIN_AXES'
                joint["btt_joint"] = part
                joint.parent = self.assets[key]
                joint.location = self.pivots[k]
                coll.objects.link(joint)
                part_objs[k] = joint
            mesh = bpy.data.meshes.new(f"{key[0]}/{part}/{bevel:g}")
            mesh.from_pydata(verts, [], faces)
            slots = {}
            for poly, (color, mat) in zip(mesh.polygons, surfaces):
                if (color,mat) not in slots:
                    slots[(color,mat)] = len(slots)
                    mesh.materials.append(studio_material(color, mat))
                poly.material_index = slots[(color,mat)]
            mesh.validate(verbose=False)
            mesh.update()
            obj = bpy.data.objects.new(mesh.name, mesh)
            coll.objects.link(obj)
            obj.parent = part_objs[k]
            if bevel > 1e-6:
                mod = obj.modifiers.new("Hand-cut edge", "BEVEL")
                mod.width = bevel
                mod.segments = 1
                mod.limit_method = 'ANGLE'
                mod.angle_limit = 0.42
                mod.use_clamp_overlap = True
        bpy.context.view_layer.update()
        for screen in bpy.data.screens:
            for area in screen.areas:
                if area.type == 'VIEW_3D':
                    viewport = area.spaces.active
                    viewport.shading.type='SOLID'
                    viewport.shading.color_type='MATERIAL'
                    viewport.shading.show_cavity=True
                    viewport.overlay.show_extras=False
                    viewport.region_3d.view_distance = self.spacing()*1.4
                    viewport.region_3d.view_location = (0,0,min(3,self.spacing()/5))
        return self.assets

    def spacing(self):
        # Every asset has an independent authoring rack position.
        extent = getattr(self, '_width', None)
        if extent is None:
            extent = max((abs(p[0]) for points,_,_ in self.objects.values() for p in points), default=1)
            self._width = extent = max(4, extent*2.4+1)
        return extent

def export(path):
    """Export evaluated Blender geometry, in each joint's local coordinates."""
    dg = bpy.context.evaluated_depsgraph_get()
    roots = sorted((o for o in bpy.context.scene.objects if "btt_asset" in o),
                   key=lambda o: (o['btt_asset'], o['btt_lod']))
    if not roots:
        raise ValueError("No model roots in scene")
    payload = bytearray(struct.pack("<4sI", b'BTM2', len(roots)))
    results = ["model,lod,parts,triangles,skipped,minX,minY,minZ,maxX,maxY,maxZ"]
    for root in roots:
        name, lod = root['btt_asset'], root['btt_lod']
        parts = sorted((o for o in root.children if 'btt_joint' in o), key=lambda o:o['btt_joint'])
        payload += struct.pack("<32sII", name32(name), lod, len(parts))
        rejected = triangles = 0
        low, high = [1e9]*3, [-1e9]*3
        for joint in parts:
            pivot = game(joint.matrix_local.translation)
            batches = defaultdict(list)
            for obj in sorted(joint.children, key=lambda o:o.name):
                if obj.type != 'MESH': continue
                evaluated = obj.evaluated_get(dg)
                mesh = evaluated.to_mesh()
                mesh.calc_loop_triangles()
                # Part rotations and object transforms can be edited in the .blend.
                xform = joint.matrix_local.copy()
                xform.translation = (0,0,0)
                xform = xform @ evaluated.matrix_local
                pts = [Vector(game(xform @ v.co)) for v in mesh.vertices]
                for tri in mesh.loop_triangles:
                    p,q,r = (pts[i] for i in tri.vertices)
                    n = (q-p).cross(r-p)
                    if n.length_squared < 1e-15:
                        if rejected < 2:
                            print(f"{name} L{lod} skipped flat face on {obj.name}, "
                                  f"point {tuple(round(k,4) for k in p)}")
                        rejected += 1
                        continue
                    n.normalize()
                    for v in (p,q,r):
                        for k in (0,1,2):
                            value = v[k]+pivot[k]
                            if not isfinite(value) or abs(value) > 4000: raise ValueError(name)
                            low[k] = min(low[k], value)
                            high[k] = max(high[k], value)
                    mat = mesh.materials[tri.material_index]
                    slot = list(COLORS).index(mat["btt_colour"])
                    material = MATERIALS.index(mat["btt_material"])
                    batches[(slot, material, mat["btt_srgb"])].append(struct.pack("<12f", *p,*q,*r,*n))
                    triangles += 1
                evaluated.to_mesh_clear()
            payload += struct.pack("<32s3fI", name32(joint['btt_joint']), *pivot, len(batches))
            for (slot, mat, colour), faces in sorted(batches.items()):
                payload += struct.pack("<4I", slot,mat,colour,len(faces))
                payload += b''.join(faces)
        if triangles == 0:
            raise ValueError(f"{name} level {lod} is empty")
        result = f"{name},{lod},{len(parts)},{triangles},{rejected},"+",".join(f"{v:.4f}" for v in low+high)
        results.append(result)
        print(result)
    path.parent.mkdir(exist_ok=True, parents=True)
    temp = path.with_suffix(".btm.tmp")
    temp.write_bytes(payload)
    temp.replace(path)
    path.with_suffix(".csv").write_text("\n".join(results)+"\n")
    print(f"Baked {len(roots)} models to {path} · {len(payload)} bytes")

def main():
    cli = argparse.ArgumentParser()
    cli.add_argument("art", type=Path)
    cli.add_argument("--out", type=Path, required=True)
    cli.add_argument("--studio", type=Path, default=Path("art/Studio"))
    opts = cli.parse_args(sys.argv[sys.argv.index("--")+1:])
    src = opts.art.resolve()
    if src.suffix == ".blend":
        bpy.ops.wm.open_mainfile(filepath=str(src), use_scripts=False)
    elif src.suffix == ".py":
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.preferences.filepaths.save_version = 0
        atelier = Atelier()
        runpy.run_path(str(src))["create"](atelier)
        atelier.realise()
        opts.studio.mkdir(exist_ok=True,parents=True)
        blend = opts.studio.resolve() / (src.stem+".blend")
        bpy.ops.wm.save_as_mainfile(filepath=str(blend), compress=True, check_existing=False)
    else:
        raise ValueError("Expect a Blender studio script or .blend")
    export(opts.out.resolve() / (src.stem+".btm"))

if __name__=="__main__":
    main()
