"""Convert selected BTM2 parts to editable glTF 2.0 binary meshes, without Blender."""
import json
import math
import struct
from pathlib import Path

LAB = Path(__file__).resolve().parent
PACKS = LAB.parents[1] / "art" / "Packs"
MATERIALS = "matte road field water window auto lamp tail paint leaf metal rubber roof office beacon trim contact mark glow sign gravel stone grass sand police lit screen".split()
FACE = struct.Struct("<12f")


def read_parts(path, model, lod):
    """Read exactly one detail level. Part coordinates remain relative to their pivots."""
    data = path.read_bytes()
    cursor = 0

    def take(layout):
        nonlocal cursor
        values = struct.unpack_from(layout, data, cursor)
        cursor += struct.calcsize(layout)
        return values

    magic, count = take("<4sI")
    if magic != b"BTM2":
        raise ValueError(f"unknown pack format in {path.name}")
    for _ in range(count):
        name, level, part_count = take("<32sII")
        selected = name.rstrip(b"\0").decode("ascii") == model and level == lod
        parts = []
        for _ in range(part_count):
            label, x, y, z, batches = take("<32s3fI")
            pieces = []
            for _ in range(batches):
                channel, material, color, faces = take("<4I")
                end = cursor + faces * FACE.size
                if end > len(data):
                    raise ValueError(f"truncated face data in {path.name}")
                if selected:
                    pieces.append((channel, MATERIALS[material], color, memoryview(data)[cursor:end]))
                cursor = end
            if selected:
                parts.append((label.rstrip(b"\0").decode("ascii"), (x, y, z), pieces))
        if selected:
            return parts
    raise ValueError(f"{model} L{lod} missing from {path.name}")


def glb(label, batches, paint=None):
    blob = bytearray()
    views, accessors, primitives, materials = [], [], [], []

    def accessor(raw, target, component, kind, count, **bounds):
        blob.extend(bytes(-len(blob) % 4))
        views.append(dict(buffer=0, byteOffset=len(blob), byteLength=len(raw), target=target))
        blob.extend(raw)
        accessors.append(dict(bufferView=len(views)-1, componentType=component,
                              type=kind, count=count, **bounds))
        return len(accessors)-1

    def linear(byte):
        s = byte/255
        return s/12.92 if s <= .04045 else ((s+.055)/1.055)**2.4

    triangle_count = 0
    for channel, surface, color, raw in batches:
        vertices, indices = {}, []
        for face in FACE.iter_unpack(raw):
            for offset in (0, 3, 6):
                vertex = face[offset:offset+3] + face[9:12]
                indices.append(vertices.setdefault(vertex, len(vertices)))
        triangle_count += len(indices)//3
        axes = list(zip(*vertices))[:3]
        position = accessor(b"".join(struct.pack("<3f", *v[:3]) for v in vertices),
                            34962, 5126, "VEC3", len(vertices), min=list(map(min, axes)),
                            max=list(map(max, axes)))
        normal = accessor(b"".join(struct.pack("<3f", *v[3:]) for v in vertices),
                          34962, 5126, "VEC3", len(vertices))
        # These studio meshes use metres, Y up and locally CCW triangles, as glTF does.
        index = accessor(struct.pack(f"<{len(indices)}I", *indices), 34963, 5125, "SCALAR", len(indices))
        if paint is not None and channel in (1, 2, 3):
            source = [(paint >> shift) & 255 for shift in (16, 8, 0)]
            if channel == 2:
                source = [round(c * .664) for c in source]
            elif channel == 3:
                source = [round(c * .82 + .18 * 255) for c in source]
            color = (source[0] << 16) | (source[1] << 8) | source[2]
        rgb = [linear((color >> shift) & 255) for shift in (16, 8, 0)]
        materials.append(dict(name=f"{surface}_{channel}_{color:06x}", doubleSided=True,
                              pbrMetallicRoughness=dict(baseColorFactor=rgb+[1],
                                  metallicFactor={"metal": .8, "auto": .31}.get(surface, 0),
                                  roughnessFactor=.14 if surface in ("window", "auto", "metal") else .72)))
        primitives.append(dict(attributes=dict(POSITION=position, NORMAL=normal),
                               indices=index, material=len(materials)-1))
    doc = dict(asset=dict(version="2.0", generator="Hard Shoulder FM atelier exchange"),
               scene=0, scenes=[dict(nodes=[0])], nodes=[dict(name=label, mesh=0)],
               meshes=[dict(name=label, primitives=primitives)], materials=materials,
               accessors=accessors, bufferViews=views, buffers=[dict(byteLength=len(blob))])
    header = json.dumps(doc, separators=(",", ":"), allow_nan=False).encode()
    header += b" " * (-len(header) % 4)
    blob.extend(bytes(-len(blob) % 4))
    payload = struct.pack("<I4s", len(header), b"JSON") + header + struct.pack("<I4s", len(blob), b"BIN\0") + blob
    return struct.pack("<4sII", b"glTF", 2, len(payload)+12) + payload, triangle_count


def prepare(output):
    scene = json.loads((LAB/"scene.json").read_text())
    output.mkdir(parents=True, exist_ok=True)
    records = []
    for serial, instance in enumerate(scene):
        paint = int(instance["paint"],16) if "paint" in instance else None
        parts = read_parts(PACKS/instance["pack"], instance["model"], instance["lod"])
        yaw = math.radians(instance["yaw"])
        for label, pivot, batches in parts:
            asset = f"hs{serial}_{instance['model']}_{label}"
            data, triangles = glb(asset, batches, paint)
            (output/(asset+".glb")).write_bytes(data)
            x, up, y = (v*100 for v in pivot)
            dx, dy = x*math.cos(yaw)-y*math.sin(yaw), x*math.sin(yaw)+y*math.cos(yaw)
            ox, oy, oz = instance["location_cm"]
            records.append(dict(file=asset+".glb", label=f"{instance['label']} / {label}",
                                location=[ox+dx, oy+dy, oz+up], yaw=instance["yaw"],
                                triangles=triangles, materials=len(batches)))
    (output/"parts.json").write_text(json.dumps(records, indent=2)+"\n")
    return records


if __name__ == "__main__":
    import argparse
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--output", type=Path, default=LAB.parents[1]/"Build"/"HardShoulder"/"UELab"/"Exchange")
    parts = prepare(cli.parse_args().output)
    print(f"{len(parts)} mesh parts, {sum(p['triangles'] for p in parts)} source triangles")
