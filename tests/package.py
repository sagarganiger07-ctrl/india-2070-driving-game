"""Builds build/INDIA_2070.zip: project + portable Godot, ready to unzip and play."""
import os, zipfile
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
exe = os.path.join(root, '..', 'tools', 'godot-4.8', 'Godot_v4.8-stable_win64.exe')
out = os.path.join(root, 'build', 'INDIA_2070.zip')
os.makedirs(os.path.dirname(out), exist_ok=True)
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for d, ds, fs in os.walk(root):
        ds[:] = [x for x in ds if x not in ('.godot', 'build', '__pycache__', '.git', '.github', 'web', 'engine', '.playwright-mcp')]
        for f in fs:
            p = os.path.join(d, f)
            z.write(p, os.path.join('INDIA_2070', os.path.relpath(p, root)))
    z.write(exe, 'INDIA_2070/engine/Godot_v4.8-stable_win64.exe')
print(out, round(os.path.getsize(out) / 1e6, 1), 'MB')
