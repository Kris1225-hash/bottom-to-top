"""Run a private offscreen UE instance with a local DDC and a wall-clock deadline."""
import argparse
import datetime
import json
import os
from pathlib import Path
import signal
import shutil
import subprocess
import sys

from exchange import prepare

source = Path(__file__).resolve().parent
parser = argparse.ArgumentParser(description=__doc__)
mode = parser.add_mutually_exclusive_group()
mode.add_argument("--save", action="store_true", help="build a new editable Tin Can studio project")
mode.add_argument("--reopen", action="store_true", help="check the last saved project in a fresh process")
options = parser.parse_args()
work = source.parents[1] / "Build"
stamp = datetime.datetime.now().strftime("%Y%m%d-%H%M%S-%f")
if options.reopen:
    studios = sorted((work / "UE").glob("*/Content/TinCan.umap"))
    if not studios:
        sys.exit("Create a studio with --save first.")
    lab = studios[-1].parent.parent
else:
    lab = work / "UE" / stamp[2:15] if options.save else work / "HardShoulder" / "UELab"
    if options.save and lab.exists():
        sys.exit("A studio for this second already exists. Nothing was overwritten.")
    # Reflink the last shader cache on APFS. The fresh project's own copy
    # remains separate from other saved levels, logs and editor preferences.
    if options.save:
        previous = sorted((work / "UE").glob("*/Saved/DDC"))
        if previous:
            (lab / "Saved").mkdir(parents=True, exist_ok=True)
            subprocess.run(["/bin/cp", "-cR", str(previous[-1]), str(lab / "Saved")], check=True)
if len(str(lab / "Saved" / "DDC")) > 119:
    sys.exit("Unreal limits the filesystem cache path to 119 characters. Use a shorter checkout path.")
project = lab / ("TinCan.uproject" if options.save or options.reopen else "UELab.uproject")
engine = Path(os.environ.get("UE_ENGINE_DIR", Path.home().parent / "Shared/Epic Games/UE_5.9/Engine"))
editor = engine / "Binaries/Mac/UnrealEditor-Cmd"
if not editor.is_file():
    sys.exit("Set UE_ENGINE_DIR to the installed Unreal 5.9 Engine folder.")
for folder in ("Config", "Content", "Runs"):
    (lab / folder).mkdir(parents=True, exist_ok=True)
if not options.reopen:
    shutil.copyfile(source / "UELab.uproject", project)
    for item in (source / "Config").glob("*.ini"):
        shutil.copyfile(item, lab / "Config" / item.name)
    prepare(lab / "Exchange")
out = lab / "Runs" / stamp
out.mkdir(parents=True)
print("project", project.relative_to(work), flush=True)
print(f"evidence and live logs in Runs/{out.name}", flush=True)
env = dict(os.environ, FORECOURT_OUTPUT=str(out), FORECOURT_EXCHANGE=str(lab / "Exchange"))
env["FORECOURT_MODE"] = "save" if options.save else "reopen" if options.reopen else "transient"
env.setdefault("DEVELOPER_DIR", "/Applications/Xcode.app/Contents/Developer")
for sdk in ("macosx", "iphoneos"):
    subprocess.run(["/usr/bin/xcrun", "--no-cache", "--sdk", sdk, "metal", "-v"], check=True, env=env)
args = [str(editor), str(project),
        f"-ExecutePythonScript={source / 'forecourt.py'}", "-RenderOffScreen", "-unattended",
        "-ini:EditorPerProjectUserSettings:[/Script/ModelContextProtocol.ModelContextProtocolSettings]:bAutoStartServer=False,[/Script/UnrealEd.EditorLoadingSavingSettings]:bAutoSaveEnable=False,[/Script/UnrealEd.EditorPerformanceSettings]:bThrottleCPUWhenNotForeground=False",
        "-metalsm6", "-nosplash", "-nosound", "-NoCEF", "-NoLoadingScreen", "-NoLiveCoding",
        "-NoSourceControl", "-noanalytics", "-NoCrashReports", "-NoCrashDialog", "-NoWrite", "-DDC=Forecourt",
        f"-UserDir={lab / 'ScratchUser'}", f"-abslog={out / 'editor.log'}",
        "-windowed", "-ResX=1280", "-ResY=720", "-stdout", "-FullStdOutLogOutput", "-FORCELOGFLUSH"]
with (out / "stdout.log").open("wb") as log:
    proc = subprocess.Popen(args, env=env, cwd=lab, stdout=log, stderr=subprocess.STDOUT,
                            stdin=subprocess.DEVNULL, start_new_session=True)
    try:
        rc = proc.wait(timeout=int(os.environ.get("FORECOURT_TIMEOUT", 1800)))
    except (KeyboardInterrupt, subprocess.TimeoutExpired):
        os.killpg(proc.pid, signal.SIGTERM)
        try:
            proc.wait(timeout=10)
        except subprocess.TimeoutExpired:
            os.killpg(proc.pid, signal.SIGKILL)
            proc.wait()
        raise
if rc or not (out / "result.json").exists():
    sys.exit(f"editor exited {rc}; inspect Runs/{out.name}")
if options.save:
    if not (lab / "Content/TinCan.umap").is_file():
        sys.exit("The editor returned without saving the map.")
    settings = lab / "Config/DefaultEngine.ini"
    settings.write_text(settings.read_text().replace("/Engine/Maps/Entry", "/Game/TinCan")
                        .replace("t.MaxFPS=30", "t.MaxFPS=60"))
result = json.loads((out / "result.json").read_text())
print(json.dumps(result, indent=2))
sys.exit(0 if result["verified_shadow_switch"] else 1)
