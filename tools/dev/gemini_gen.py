import sys, os, json, base64, subprocess

def load_key():
    """GEMINI_API_KEY from the environment or the repo's .env; placeholder inside a proxied cloud session."""
    if os.environ.get("GEMINI_API_KEY"):
        return os.environ["GEMINI_API_KEY"]
    env = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".env")
    if os.path.exists(env):
        for line in open(env):
            k, _, v = line.strip().partition("=")
            if k == "GEMINI_API_KEY" and v:
                return v.strip().strip('"').strip("'")
    return "proxy-injected"

model, out, prompt = sys.argv[1], sys.argv[2], sys.argv[3]
aspect = sys.argv[4] if len(sys.argv) > 4 else "1:1"
body = {"contents": [{"parts": [{"text": prompt}]}],
        "generationConfig": {"responseModalities": ["IMAGE"], "imageConfig": {"aspectRatio": aspect}}}
# key goes in through curl's stdin config, not argv
cfg = 'header = "x-goog-api-key: %s"\n' % load_key()
r = subprocess.run(["curl", "-s", "--max-time", "240", "-K", "-", f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent",
                    "-H", "Content-Type: application/json", "-d", json.dumps(body)], input=cfg, capture_output=True, text=True)
try:
    d = json.loads(r.stdout)
    for p in d["candidates"][0]["content"]["parts"]:
        if "inlineData" in p:
            open(out, "wb").write(base64.b64decode(p["inlineData"]["data"]))
            print("ok", out); sys.exit(0)
    print("noimg", out, str(d)[:300])
except Exception as e:
    print("err", out, e, r.stdout[:400])
