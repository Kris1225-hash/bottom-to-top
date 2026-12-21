"""Editor-only forecourt. Each run writes evidence into its own directory."""
import json
import os
import re
import time
import traceback
from pathlib import Path

import unreal as u

out = Path(os.environ["FORECOURT_OUTPUT"])
out.mkdir(parents=True, exist_ok=True)
scene_mode = os.environ["FORECOURT_MODE"]
keeping = scene_mode == "save"
actors = u.get_editor_subsystem(u.EditorActorSubsystem)
level = u.get_editor_subsystem(u.LevelEditorSubsystem)
editor = u.get_editor_subsystem(u.UnrealEditorSubsystem)
V, R, C = u.Vector, u.Rotator, u.LinearColor
palette = {
    "signal": ((0.58, 0.022, 0.015), .24), "cream": ((.94, .8, .51), .28),
    "glass": ((.025, .085, .11), .09), "tyre": ((.017, .016, .015), .85),
    "trim": ((.025, .033, .035), .44), "steel": ((.35, .41, .43), .22),
    "tarmac": ((.04, .054, .057), .11), "stucco": ((.4, .37, .27), .91),
    "teal": ((.035, .17, .16), .57), "lens": ((.91, .86, .64), .1),
    "amber": ((.72, .23, .019), .24),
}


def spawn(cls, xyz, rotation=None):
    return actors.spawn_actor_from_class(cls, V(*xyz), rotation or R(), not keeping)


def part(name, xyz, size, paint, shape="Cube", rotation=None):
    actor = spawn(u.StaticMeshActor, xyz, rotation)
    actor.set_actor_label(name)
    comp = actor.static_mesh_component
    comp.set_mobility(u.ComponentMobility.MOVABLE)
    comp.set_static_mesh(meshes[shape])
    actor.set_actor_scale3d(V(*(v / 100 for v in size)))
    comp.set_material(0, materials[paint])


def import_studio_parts():
    exchange = Path(os.environ["FORECOURT_EXCHANGE"])
    records = json.loads((exchange/"parts.json").read_text())
    tools = u.AssetToolsHelpers.get_asset_tools()
    for item in records:
        source = exchange/item["file"]
        task = u.AssetImportTask()
        task.set_editor_property("filename", str(source))
        task.set_editor_property("destination_path", "/Game/Forecourt/" + source.stem)
        task.set_editor_property("automated", True)
        task.set_editor_property("save", keeping)
        tools.import_asset_tasks([task])
        imported = [obj for obj in task.get_objects() if isinstance(obj, u.StaticMesh)]
        if len(imported) != 1:
            raise RuntimeError(f"{source.name} returned {len(imported)} static meshes")
        mesh = imported[0]
        actor = spawn(u.StaticMeshActor, item["location"], R(yaw=item["yaw"]))
        actor.set_actor_label(item["label"])
        component = actor.static_mesh_component
        component.set_mobility(u.ComponentMobility.MOVABLE)
        component.set_static_mesh(mesh)
        if component.get_num_materials() < 1 or component.get_material(0) is None:
            raise RuntimeError(f"{source.name} has no imported materials")
        u.log(f"Forecourt placed {item['label']} ({item['triangles']} source triangles)")
    (out/"parts.json").write_text(json.dumps(records, indent=2))


def build():
    global world, meshes, materials, camera
    world = u.EditorLoadingAndSavingUtils.new_blank_map(False)
    meshes = {n: u.load_asset("/Engine/BasicShapes/" + n) for n in ("Cube", "Cylinder")}
    parent = u.load_asset("/Engine/BasicShapes/BasicShapeMaterial")
    colors = u.MaterialEditingLibrary.get_vector_parameter_names(parent)
    roughness = u.MaterialEditingLibrary.get_scalar_parameter_names(parent)
    u.log(f"Forecourt material vectors {colors}, scalars {roughness}")
    if not colors or not roughness:
        raise RuntimeError("engine shape material missing expected parameters")
    color_name = next((n for n in colors if str(n).lower() == "color"), colors[0])
    rough_name = next((n for n in roughness if str(n).lower() == "roughness"), roughness[0])
    materials = {}
    for name, (rgb, rough) in palette.items():
        if keeping:
            mat = u.AssetToolsHelpers.get_asset_tools().create_asset(
                "MI_" + name, "/Game/Forecourt/Studio", u.MaterialInstanceConstant,
                u.MaterialInstanceConstantFactoryNew())
            lib = u.MaterialEditingLibrary
            lib.set_material_instance_parent(mat, parent)
            if not lib.set_material_instance_vector_parameter_value(mat, color_name, C(*rgb, 1)):
                raise RuntimeError("Missing studio colour parameter")
            if not lib.set_material_instance_scalar_parameter_value(mat, rough_name, rough):
                raise RuntimeError("Missing studio surface parameter")
            lib.update_material_instance(mat)
            if not u.EditorAssetLibrary.save_loaded_asset(mat):
                raise RuntimeError("Could not save the studio finish " + name)
        else:
            mat = u.MaterialLibrary.create_dynamic_material_instance(world, parent)
            mat.set_vector_parameter_value(color_name, C(*rgb, 1))
            mat.set_scalar_parameter_value(rough_name, rough)
        materials[name] = mat

    part("Rain polished forecourt", (0,100,-9), (4200,3500,18), "tarmac")
    for x in (-450, -210, 230, 470):
        part("Bay paint", (x, 10, .3), (4,430,.6), "cream")
    for x in (-500,500):
        part("Forecourt bollard", (x,160,45), (21,21,90), "cream", "Cylinder")
        part("Reflective band", (x,160,73), (22,22,11), "signal", "Cylinder")

    import_studio_parts()
    sun = spawn(u.DirectionalLight, (30,30,500), R(pitch=-32, yaw=56))
    key = sun.get_component_by_class(u.DirectionalLightComponent)
    key.set_mobility(u.ComponentMobility.MOVABLE)
    key.set_intensity(5.7)
    key.set_light_color(C(.97,.82,.66,1))
    key.set_light_source_angle(5)
    rect_pos = (-170,-245,310)
    rect = spawn(u.RectLight, rect_pos, u.MathLibrary.find_look_at_rotation(V(*rect_pos), V(0,60,45)))
    soft = rect.get_component_by_class(u.RectLightComponent)
    soft.set_mobility(u.ComponentMobility.MOVABLE)
    soft.set_light_color(C(.57,.76,1,1))
    soft.set_intensity_units(u.LightUnits.LUMENS)
    soft.set_intensity(3150)
    soft.set_source_width(150)
    soft.set_source_height(72)
    soft.set_attenuation_radius(1500)
    # A warm strip over the open bay gives the finish an independent
    # highlight. Its shadow toggle follows the other two lights.
    strip = spawn(u.RectLight, (138,318,267), R(pitch=-49, yaw=-106))
    rim = strip.get_component_by_class(u.RectLightComponent)
    rim.set_mobility(u.ComponentMobility.MOVABLE)
    rim.set_light_color(C(1,.43,.145,1))
    rim.set_intensity_units(u.LightUnits.LUMENS)
    rim.set_intensity(1900)
    rim.set_source_width(284)
    rim.set_source_height(21)
    rim.set_attenuation_radius(750)
    # This stays editable as type, with no baked logo or imported font.
    board = spawn(u.TextRenderActor, (34,420,413), R(yaw=-90))
    board.set_actor_label("Tin Can • repair and recovery")
    logo = board.get_component_by_class(u.TextRenderComponent)
    logo.set_text("T I N   C A N       /       M O T O R S")
    logo.set_world_size(44)
    logo.set_horizontal_alignment(u.HorizTextAligment.EHTA_CENTER)
    logo.set_text_render_color(u.Color(19,35,43,255))
    eye = (-489,-703,163)
    rot = u.MathLibrary.find_look_at_rotation(V(*eye), V(-9,69,128))
    camera = spawn(u.CameraActor, eye, rot)
    camera.camera_component.set_field_of_view(57)
    camera.set_actor_label("HSFM_Camera")
    actors.clear_actor_selection_set()
    editor.set_level_viewport_camera_info(V(*eye), rot)
    level.editor_set_game_view(True)
    if keeping:
        u.EditorLoadingAndSavingUtils.save_dirty_packages(False, True)
        if not u.EditorLoadingAndSavingUtils.save_map(world, "/Game/TinCan"):
            raise RuntimeError("Could not save the Tin Can level")


def reopen():
    global world, camera
    world = u.EditorLoadingAndSavingUtils.load_map("/Game/TinCan")
    objects = {a.get_actor_label(): a for a in actors.get_all_level_actors()}
    camera = objects["HSFM_Camera"]
    editor.set_level_viewport_camera_info(camera.get_actor_location(), camera.get_actor_rotation())
    level.editor_set_game_view(True)
    parts = json.loads((Path(os.environ["FORECOURT_EXCHANGE"]) / "parts.json").read_text())
    for item in parts:
        component = objects[item["label"]].static_mesh_component
        if not component.static_mesh or not component.get_material(0):
            raise RuntimeError("Lost a model or finish on reload")
    (out/"parts.json").write_text(json.dumps(parts, indent=2))


def command(line):
    u.SystemLibrary.execute_console_command(world, line)


def frames(count):
    for _ in range(count):
        level.editor_invalidate_viewports()
        yield


def sequence():
    if scene_mode == "reopen":
        reopen()
    else:
        build()
    u.AutomationLibrary.finish_loading_before_screenshot()
    report = {}
    hardware = {}
    for mode in (0, 1):
        name = ("off", "on")[mode]
        command(f"r.RayTracing.Shadows {mode}")
        if u.SystemLibrary.get_console_variable_int_value("r.RayTracing.Shadows") != mode:
            raise RuntimeError(f"shadow cvar rejected mode {mode}")
        yield from frames(12)
        png = out / (name + ".png")
        task = u.AutomationLibrary.take_high_res_screenshot(1920,1080,str(png),camera)
        if not task.is_valid_task():
            raise RuntimeError("no active rendering viewport")
        while not task.is_task_done() or not png.is_file():
            yield from frames(1)
        # Restore the lab's fixed camera after the screenshot task leaves pilot mode.
        editor.set_level_viewport_camera_info(camera.get_actor_location(), camera.get_actor_rotation())
        yield from frames(4)
        dump = out / (name + "-passes")
        command(f'DumpGPU -path="{dump}"')
        status = dump / "Base/Status.txt"
        while not status.exists() or status.read_text().strip() != "ok":
            yield from frames(1)
        info = json.loads((dump / "Base/Infos.json").read_text(encoding="utf-8-sig"))
        hardware[name] = {key: info.get(key) for key in ("RHI", "RHIMaxFeatureLevel", "GPUDeviceDescription")}
        records = (dump / "Base/Passes.json").read_text()
        names = re.findall(r'"EventName"\s*:\s*"([^"]+)"', records)
        if not any("BasePass" in n for n in names):
            raise RuntimeError(f"{name} dump contains no scene base pass")
        report[name] = [n for n in names if n.startswith("RayTracedShadow")]
        u.log(f"Forecourt {name}: {len(names)} passes, RT shadow passes {report[name]}")
    metal_sm6 = all(v["RHI"] == "Metal" and v["RHIMaxFeatureLevel"] == "SM6" for v in hardware.values())
    verified = metal_sm6 and bool(report["on"]) and not report["off"]
    (out/"result.json").write_text(json.dumps({"mode": scene_mode, "verified_shadow_switch": verified, "hardware": hardware, "shadow_passes": report}, indent=2))
    if not verified:
        raise RuntimeError("RT shadow pass evidence inconclusive")


workflow = sequence()
started = time.monotonic()


def tick(_):
    try:
        if time.monotonic() - started > 900:
            raise TimeoutError("forecourt capture or gpu dump timed out; see editor log")
        next(workflow)
        return
    except StopIteration:
        u.log("FORECOURT_COMPLETE")
    except Exception:
        reason = traceback.format_exc()
        u.log_error(reason)
        (out/"error.txt").write_text(reason)
    u.unregister_slate_post_tick_callback(handle)
    u.EditorPythonScripting.set_keep_python_script_alive(False)


u.EditorPythonScripting.set_keep_python_script_alive(True)
handle = u.register_slate_post_tick_callback(tick)
