#!/usr/bin/env python3
"""Make sure a Studio model is loaded with at least the given context; load it only when not.
usage: studio_ensure.py <model id> [context=65536] [gguf variant]"""
import json, os, subprocess, sys, urllib.request
p = json.load(open(os.path.expanduser("~/.pi/agent/models.json")))["providers"]["studio"]
model, ctx = sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 65536
r = urllib.request.Request(p["baseUrl"].rstrip("/") + "/models", headers={"Authorization": "Bearer " + p["apiKey"]})
m = [x for x in json.load(urllib.request.urlopen(r, timeout=30))["data"] if x["id"] == model]
if m and m[0].get("loaded") and (m[0].get("context_length") or 0) >= ctx:
    sys.exit(0)
here = os.path.dirname(os.path.abspath(__file__))
sys.exit(subprocess.call([sys.executable, os.path.join(here, "championship/model_bench/studio_load.py"), model, str(ctx), *sys.argv[3:4]]))
