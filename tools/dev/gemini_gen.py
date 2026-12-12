import sys, json, base64, subprocess
model, out, prompt = sys.argv[1], sys.argv[2], sys.argv[3]
aspect = sys.argv[4] if len(sys.argv) > 4 else "1:1"
body = {"contents": [{"parts": [{"text": prompt}]}],
        "generationConfig": {"responseModalities": ["IMAGE"], "imageConfig": {"aspectRatio": aspect}}}
r = subprocess.run(["curl", "-s", "--max-time", "240", f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent",
                    "-H", "x-goog-api-key: proxy-injected", "-H", "Content-Type: application/json", "-d", json.dumps(body)], capture_output=True, text=True)
try:
    d = json.loads(r.stdout)
    for p in d["candidates"][0]["content"]["parts"]:
        if "inlineData" in p:
            open(out, "wb").write(base64.b64decode(p["inlineData"]["data"]))
            print("ok", out); sys.exit(0)
    print("noimg", out, str(d)[:300])
except Exception as e:
    print("err", out, e, r.stdout[:400])
