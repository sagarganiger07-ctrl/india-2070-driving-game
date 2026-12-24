"""Packs captured WebGL programs into web/programs.json (each distinct source line is stored once).
usage: python web/pack_programs.py menu.json game1.json game2.json ...
The captures are lists of {s: [fragment, vertex], a: attributes, t: transform feedback, d: draw calls};
the programs of the first file are compiled before the game shows, the others in the background."""
import json, sys, os, gzip
lines, ids, shaders, sid, progs, seen, first = [], {}, [], {}, [], set(), 0
def shader(src):
    if src not in sid:
        runs = []   # runs of consecutive lines as start, count
        for l in src.split('\n'):
            if l not in ids:
                ids[l] = len(lines); lines.append(l)
            i = ids[l]
            if runs and runs[-1][0] + runs[-1][1] == i: runs[-1][1] += 1
            else: runs.append([i, 1])
        sid[src] = len(shaders)
        shaders.append([x for r in runs for x in r])
    return sid[src]
for path in sys.argv[1:]:
    for p in json.load(open(path, encoding='utf8')):
        if len(p['s']) != 2: continue
        frag, vert = p['s']   # the engine attaches the fragment shader first
        if '#define BASE_PASS' in frag and '#define DISABLE_LIGHTMAP' not in frag: continue   # never drawn, see warm.js
        key = json.dumps([p['s'], p['a'], p['t']])
        if key in seen: continue
        seen.add(key)
        progs.append([shader(vert), shader(frag), p['a'], p['t']])
    first = first or len(progs)
data = json.dumps({'first': first, 'lines': lines, 'shaders': shaders, 'programs': progs}, separators=(',', ':'))
open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'programs.json'), 'w', encoding='utf8', newline='\n').write(data)
print(len(progs), 'programs,', first, 'before the menu,', len(data) // 1024, 'KB,', len(gzip.compress(data.encode())) // 1024, 'KB compressed')
