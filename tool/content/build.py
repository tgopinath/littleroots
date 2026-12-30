"""Compiles and validates content: python3 tool/content/build.py [countries.geojson]. Writes assets/content/*.json, assets/translations/*.json, docs/03_CURRICULUM.md."""
import json, math, os, re, sys
H = os.path.dirname(os.path.abspath(__file__)); R = os.path.dirname(os.path.dirname(H)); sys.path.insert(0, H)
from activities import ACT; from stories import STORIES; from parent_guide import GUIDE; from strokes import STROKES
LANG = ('en', 'ta', 'hi'); err = []
rd = lambda f: [l.rstrip('\n').split('|') for l in open(os.path.join(H, f), encoding='utf8') if l.strip() and l[0] != '#']
def names(f):
    out = {}
    for x in rd(f):
        if len(x) != 4 or not all(x): err.append('%s: %r' % (f, x)); continue
        if x[0] in out: err.append('duplicate ' + x[0])
        out[x[0]] = dict(zip(LANG, x[1:]))
    return out
OBJ, LAB, STR = names('names.txt'), names('labels.txt'), names('strings.txt')
SOUNDS = set('wood shaker bell drum drum_loud drum_soft bell_soft bell_loud pour rain birds ocean paper place'.split()) | {'x%d' % i for i in range(8)} | {'p%d' % i for i in range(13)} | {'tabla_lo', 'tabla_hi', 'tap'}
have = {f[:-5] for f in os.listdir(os.path.join(R, 'assets/objects')) if f.endswith('.webp')} if os.path.isdir(os.path.join(R, 'assets/objects')) else None
KINDS = 'o h z t c s d f q k p b bk cyl bar a wave note r rod coin m plant nq'.split() + ['hollow', 'spindle', 'counter', 'eggs', 'xylo']
used = lambda f: {'o': 1, 'h': 1}.get(f.split(':')[0]) and f.split(':')[1] or (f.split(':')[2] if f[0] in 'zq' and ':' in f and f.split(':')[2] not in ('bead',) else None)
def faces(x):
    if isinstance(x, dict):
        if isinstance(x.get('face'), str): yield x['face']
        for k, v in x.items():
            if k in ('items', 'pairs', 'cards', 'faces', 'rounds', 'groups', 'bins', 'byLang', 'scenes', 'choices', 'en', 'ta', 'hi', 'supply'): yield from faces(v)
    elif isinstance(x, list):
        for v in x: yield from faces(v)
    elif isinstance(x, str) and (x.split(':')[0] in KINDS): yield x
G = {}
for x in rd('guides.txt'):
    s, c, en, ta, hi, ages, need, prep, show, expl, safe, sup, obj, nxt = x
    G[s] = dict(id=s, category=c, title=dict(en=en, ta=ta, hi=hi), ages=ages, materials=[m.strip() for m in need.split(';')], prepare=prep, demonstrate=show, explore=expl, safety=safe, supervision=sup, objective=obj, followUp=nxt, review='pending', version=1)
ALT = dict(trace=['spoken_name', 'hands_on_guide'], draw=['large_tools', 'undo'], music=['captions'], dial=['step_buttons'], scene=['captions', 'spoken'], lesson=['captions', 'spoken'], pour=['press_and_hold'], scrub=['step_button'], frame=['tap_each'], predict=['buttons'], memory=['labels'], mix=['buttons'])
acts, ids = [], set()
for a in ACT:
    i = a['area'] + '.' + a.pop('slug'); t = lambda v: dict(zip(LANG, v))
    if i in ids: err.append('duplicate ' + i)
    ids.add(i); fs = list(faces(a['config'])); pics = sorted({used(f) for f in fs if used(f)} | ({used(a['icon'])} if a['icon'] and used(a['icon']) else set()) | set(a['config'].get('stamps', [])))
    snd = sorted({f[2:] for f in fs if f.startswith('a:')})
    d = dict(id=i, area=a['area'], order=a['order'], title=t(a['title']), say=t(a['say']), objective=a['objective'], ages=a['ages'], materials=pics or [a['type']], type=a['type'], config=a['config'], correction=a['correction'], demo='auto', completion=a['completion'],
             alternatives=ALT.get(a['type'], ['tap_to_place', 'keyboard', 'labels']), assets=dict(objects=pics, sounds=snd), extension=a['extension'], safety=a['safety'] or G[a['extension']]['safety'], review='pending', version=1, tier=a['tier'])
    if a['icon']: d['icon'] = a['icon']
    if a['langs']: d['langs'] = a['langs']
    for l in LANG:
        if not d['title'][l] or not d['say'][l]: err.append(i + ' missing ' + l)
    for f in fs + ([a['icon']] if a['icon'] else []):
        if f.split(':')[0] not in KINDS: err.append('%s: unknown face %s' % (i, f))
    for p in pics:
        if p not in OBJ: err.append('%s: no name for %s' % (i, p))
        if have is not None and p not in have: err.append('%s: no picture for %s' % (i, p))
    for s in snd:
        if s not in SOUNDS: err.append('%s: no sound %s' % (i, s))
    acts.append(d)
for a in acts:
    if a['extension'] not in G: err.append(a['id'] + ' has no guide')
for s in G.values():
    if s['followUp'] not in G or s['supervision'] not in 'TNA' or 'c_' + s['category'] not in STR: err.append('guide ' + s['id'])
ST = [dict(id=s, title=dict(zip(LANG, t)), pages=[dict(object=o, text=dict(zip(LANG, x))) for o, x in p]) for s, t, p in STORIES]
for s in ST: err += ['story %s: %s' % (s['id'], p['object']) for p in s['pages'] if p['object'] not in OBJ]
BAN = {'en': r'\b(wrong|fail|failed|score|points|win|winner|lose|loser|hurry|bad|stupid|slow learner)\b'}
def child_text(x):
    if isinstance(x, dict):
        if 'en' in x and isinstance(x['en'], str): yield x['en']
        for v in x.values(): yield from child_text(v)
    elif isinstance(x, list):
        for v in x: yield from child_text(v)
for t in list(child_text([[a['title'], a['say'], a['config']] for a in acts])) + list(child_text(ST)) + [v['en'] for v in STR.values()]:
    if re.search(BAN['en'], t, re.I): err.append('banned word: ' + t)
if err: print('\n'.join(err)); sys.exit(1)
def w(p, o, indent=None):
    p = os.path.join(R, p); os.makedirs(os.path.dirname(p), exist_ok=True); json.dump(o, open(p, 'w', encoding='utf8'), ensure_ascii=False, separators=(',', ':') if not indent else None, indent=indent)
w('assets/content/activities.json', dict(schemaVersion=1, activities=acts), 1); w('assets/content/real_world.json', dict(schemaVersion=1, guides=list(G.values())), 1); w('assets/content/stories.json', dict(schemaVersion=1, stories=ST), 1)
w('assets/content/guide.json', [dict(title=t, kind=k, body=b) for t, k, b in GUIDE], 1); w('assets/content/objects.json', dict(objects=OBJ, labels=LAB))
w('assets/content/strokes.json', {k: [[[round(x, 1), round(y, 1)] for x, y in s] for s in v] for k, v in STROKES.items()})
for l in LANG: w('assets/translations/%s.json' % l, {k: v[l] for k, v in STR.items()}, 1)
# Continents: Natural Earth 1:110m (public domain), Equal Earth projection so areas are comparable. No country borders are kept.
if len(sys.argv) > 1:
    A1, A2, A3, A4 = 1.340264, -.081106, .000893, .003796
    def pr(lo, la):
        t = math.asin(math.sqrt(3) / 2 * math.sin(math.radians(la))); t2 = t * t; t6 = t2 ** 3
        return 2 * math.sqrt(3) * math.radians(lo) * math.cos(t) / (3 * (9 * A4 * t6 * t2 + 7 * A3 * t6 + 3 * A2 * t2 + A1)), A4 * t ** 9 + A3 * t ** 7 + A2 * t ** 3 + A1 * t
    X, Y = pr(180, 0)[0], pr(0, 90)[1]
    def clip(P, side):
        out = []
        for i in range(len(P)):
            a, b = P[i - 1], P[i]; ia, ib = (a[0] >= 60) == side, (b[0] >= 60) == side
            if ia != ib: k = (60 - a[0]) / (b[0] - a[0]); out.append([60, a[1] + k * (b[1] - a[1])])
            if ib: out.append(b)
        return out
    M = {}; key = {'Africa': 'africa', 'Asia': 'asia', 'Europe': 'europe', 'North America': 'north_america', 'South America': 'south_america', 'Oceania': 'oceania', 'Antarctica': 'antarctica'}
    for f in json.load(open(sys.argv[1]))['features']:
        p = f['properties']; g = f['geometry']; k = key.get(p['CONTINENT'])
        for poly in ([g['coordinates']] if g['type'] == 'Polygon' else g['coordinates']):
            P = poly[0]; lon = sum(q[0] for q in P) / len(P); lat = sum(q[1] for q in P) / len(P); kk = k
            if p['ADMIN'] == 'France' and lon < -30: kk = 'south_america'
            if p['ADMIN'].startswith('United States') and lat < 25 and lon < -150: kk = 'oceania'
            parts = [(kk, P)]
            if p['ADMIN'] == 'Russia': parts = [('europe', clip(P, False)), ('asia', clip(P, True))] if lon > -100 else [('asia', P)]
            for kk, Q in parts:
                if kk and len(Q) > 3:
                    c = [pr(*q[:2]) for q in Q]
                    # Slivers beyond the date line and mid-Pacific specks would make these pieces as wide as the whole map.
                    if kk in ('asia', 'oceania') and sum(q[0] for q in c) / len(c) < 0: continue
                    M.setdefault(kk, []).append([[round((x + X) / (2 * X), 4), round((Y - y) / (2 * Y), 4)] for x, y in c])
    # Seen from the pole for the picture card; on the flat map it is only a strip.
    big = max((P[0] for f in json.load(open(sys.argv[1]))['features'] if f['properties']['CONTINENT'] == 'Antarctica' for P in f['geometry']['coordinates']), key=len)
    top = [((90 + q[1]) * math.sin(math.radians(q[0])), (90 + q[1]) * math.cos(math.radians(q[0]))) for q in big if q[1] > -89.5]
    M['antarctica_pole'] = [[[round(.5 + x / 70 / (X / Y), 4), round(.5 - y / 70, 4)] for x, y in top]]
    w('assets/content/continents.json', dict(aspect=round(X / Y, 4), shapes=M)); print({k: len(v) for k, v in M.items()})
done = {(a['area'], a['order']): a for a in acts}; done[('language', 35)] = dict(title=dict(en='Story library'), tier='free', type='story')
extra = {('mathematics', n): 'in Golden beads' for n in (17, 18, 19)}; extra.update({('mathematics', 20): 'in Build the number', ('mathematics', 10): 'in Numbers in order', ('mathematics', 11): 'tens, in Which is missing?', ('mathematics', 29): 'in Parts of a whole', ('mathematics', 32): 'in More or fewer', ('language', 5): 'the six naming sets', ('language', 22): 'in Movable alphabet', ('language', 23): 'in Movable alphabet', ('geography', 20): 'in Places on Earth', ('geography', 21): 'in Places on Earth', ('geography', 23): 'in Places on Earth', ('geography', 24): 'in Places on Earth', ('grace_courtesy', 16): 'in How might they feel?', ('grace_courtesy', 17): 'in How might they feel?', ('grace_courtesy', 18): 'in How might they feel?', ('art_music', 9): 'real-world guide', ('art_music', 14): 'in Rangoli', ('art_music', 16): 'in Make a story', ('art_music', 17): 'in Instruments people play', ('art_music', 25): 'Piano, Xylophone and Drums', ('art_music', 23): 'in Xylophone', ('sensorial', 25): 'in Finish the pattern', ('language', 17): 'in The missing letter'})
why = {('language', 1): 'needs licensed recordings', ('language', 2): 'needs licensed recordings', ('language', 26): 'needs recorded letter sounds', ('language', 27): 'needs recorded letter sounds', ('language', 29): 'needs recorded letter sounds', ('language', 16): 'needs recorded letter sounds', ('geography', 7): 'needs Survey of India boundaries', ('geography', 8): 'needs Survey of India boundaries', ('geography', 6): 'needs reviewed country borders', ('geography', 10): 'needs verified flag artwork', ('geography', 14): 'needs cultural review', ('geography', 13): 'needs cultural review', ('geography', 15): 'needs cultural review', ('geography', 16): 'needs cultural review'}
o = ['# 3. Curriculum and activity inventory', '', 'Generated by `tool/content/build.py`. **Built** = its own working activity. **Covered** = taught inside another one. **Planned** = not in the app.', '']; tot = [0, 0, 0]; rows = []
for ar, items in rd('inventory.txt'):
    items = items.split(';'); c = [0, 0, 0]; L = []
    for n, nm in enumerate(items, 1):
        k = (ar, n)
        if k in done: s, c[0] = 'Built: *%s* (%s%s)' % (done[k]['title']['en'], done[k]['type'], '' if done[k]['tier'] == 'free' else ', full library'), c[0] + 1
        elif k in extra: s, c[1] = 'Covered: ' + extra[k], c[1] + 1
        else: s, c[2] = 'Planned' + (': ' + why[k] if k in why else ''), c[2] + 1
        L.append('| %d | %s | %s |' % (n, nm, s))
    rows += ['', '## %s — %d built, %d covered, %d planned' % (STR[ar]['en'], *c), '', '| # | Activity | State |', '|---|---|---|'] + L; tot = [x + y for x, y in zip(tot, c)]
o += ['**Total of %d: %d built, %d covered, %d planned.** Real-world guides: %d. Stories: %d.' % (sum(tot), *tot, len(G), len(ST)), '', 'Order inside an area runs from concrete to abstract. No order is enforced.'] + rows
open(os.path.join(R, 'docs/03_CURRICULUM.md'), 'w').write('\n'.join(o) + '\n'); print(len(acts), 'activities', len(G), 'guides', tot)
