"""Uploads new/changed art/sheets/*.png to Roblox and records asset ids in art/sheets/ids.json."""
import subprocess, json, glob, os, hashlib, time, sys
from concurrent.futures import ThreadPoolExecutor
D = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'art', 'sheets')); F = D + '/ids.json'; ids = json.load(open(F)) if os.path.exists(F) else {}
UP = os.path.join(D, '..', '..', 'tools', 'dev', 'upload', 'up.sh'); H = lambda p: hashlib.md5(open(p, 'rb').read()).hexdigest()
def one(p):
    n = os.path.basename(p)[:-4]
    for t in range(5):
        op = subprocess.run(['bash', UP, p], capture_output=True, text=True).stdout.split()[-1]
        if len(op) == 36: break
        time.sleep(4 * 2 ** t)
    else: return n, None, op
    for t in range(40):
        time.sleep(2)
        try: r = json.loads(subprocess.run(['curl', '-s', f'https://apis.roblox.com/assets/v1/operations/{op}', '-H', 'x-api-key: proxy-injected'], capture_output=True, text=True).stdout)
        except ValueError: continue
        if r.get('done'): return n, r.get('response', {}).get('assetId'), H(p) if r.get('response') else r
    return n, None, 'timeout'
todo = [p for p in sorted(glob.glob(D + '/*.png')) if ids.get(os.path.basename(p)[:-4], {}).get('md5') != H(p)]
print(len(todo), 'to upload', flush=True)
with ThreadPoolExecutor(5) as ex:
    for n, a, h in ex.map(one, todo):
        if a: ids[n] = dict(id=a, md5=h); json.dump(ids, open(F, 'w'), indent=0, sort_keys=True)
        else: print('FAILED', n, h, flush=True)
print('done', len(ids))
