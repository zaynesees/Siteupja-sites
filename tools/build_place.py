#!/usr/bin/env python3
"""
Builds build/SunsetCityRP.rbxlx: a ready-to-open Roblox place containing all
scripts from src/, following the same layout as default.project.json.
For people who just want to open the game in Studio without installing Rojo.

    python3 tools/build_place.py
"""
import itertools
import os
from xml.sax.saxutils import escape

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "build", "SunsetCityRP.rbxlx")

_ref = itertools.count(1)


def ref():
    return f"RBX{next(_ref):08X}"


def cdata(text):
    return "<![CDATA[" + text.replace("]]>", "]]]]><![CDATA[>") + "]]>"


def item(cls, name, props="", children=""):
    return (
        f'<Item class="{cls}" referent="{ref()}"><Properties>'
        f'<string name="Name">{escape(name)}</string>{props}</Properties>{children}</Item>'
    )


def script_item(cls, name, path, children=""):
    with open(path, encoding="utf-8") as f:
        source = f.read()
    return item(cls, name, f'<ProtectedString name="Source">{cdata(source)}</ProtectedString>', children)


def classify(filename):
    """Rojo naming rules -> (class, instance name)."""
    for suffix, cls in ((".server.luau", "Script"), (".client.luau", "LocalScript"), (".luau", "ModuleScript")):
        if filename.endswith(suffix):
            return cls, filename[: -len(suffix)]
    return None, None


def directory(path, name):
    """A folder becomes a Folder, or a script if it has an init file."""
    init_cls, init_path, children = None, None, []
    for entry in sorted(os.listdir(path)):
        full = os.path.join(path, entry)
        if os.path.isdir(full):
            children.append(directory(full, entry))
            continue
        cls, inst_name = classify(entry)
        if cls is None:
            continue
        if inst_name == "init":
            init_cls, init_path = cls, full
        else:
            children.append(script_item(cls, inst_name, full))
    inner = "".join(children)
    if init_cls:
        return script_item(init_cls, name, init_path, inner)
    return item("Folder", name, children=inner)


def part(cls, name, pos, size, rgb, extra=""):
    color = (0xFF << 24) | (rgb[0] << 16) | (rgb[1] << 8) | rgb[2]
    x, y, z = pos
    cf = (
        f'<CoordinateFrame name="CFrame"><X>{x}</X><Y>{y}</Y><Z>{z}</Z>'
        "<R00>1</R00><R01>0</R01><R02>0</R02><R10>0</R10><R11>1</R11><R12>0</R12>"
        "<R20>0</R20><R21>0</R21><R22>1</R22></CoordinateFrame>"
    )
    sx, sy, sz = size
    props = (
        cf
        + f'<Vector3 name="size"><X>{sx}</X><Y>{sy}</Y><Z>{sz}</Z></Vector3>'
        + '<bool name="Anchored">true</bool>'
        + f'<Color3uint8 name="Color3uint8">{color}</Color3uint8>'
        + '<token name="TopSurface">0</token><token name="BottomSurface">0</token>'
        + extra
    )
    return item(cls, name, props)


def main():
    src = os.path.join(ROOT, "src")

    workspace = item(
        "Workspace",
        "Workspace",
        children=part("Part", "Baseplate", (0, -8, 0), (2048, 16, 2048), (91, 154, 76),
                      '<token name="Material">1280</token>')  # Grass
        + part("SpawnLocation", "SpawnLocation", (0, 0.5, 0), (12, 1, 12), (255, 138, 76),
               '<bool name="Neutral">true</bool><int name="Duration">0</int>'),
    )
    replicated = item("ReplicatedStorage", "ReplicatedStorage", children=directory(os.path.join(src, "shared"), "Shared"))
    server = item("ServerScriptService", "ServerScriptService", children=directory(os.path.join(src, "server"), "Server"))
    storage = item(
        "ServerStorage",
        "ServerStorage",
        children=item("Folder", "HouseModels") + item("Folder", "VehicleModels"),
    )
    player_scripts = item(
        "StarterPlayerScripts", "StarterPlayerScripts", children=directory(os.path.join(src, "client"), "Client")
    )
    starter_player = item("StarterPlayer", "StarterPlayer", children=player_scripts)

    xml = (
        '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" version="4">'
        + workspace + replicated + server + storage + starter_player
        + "</roblox>"
    )
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8") as f:
        f.write(xml)
    print(f"Wrote {os.path.relpath(OUT, ROOT)} ({len(xml) // 1024} KB)")


if __name__ == "__main__":
    main()
