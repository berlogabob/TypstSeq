#!/usr/bin/env python3
"""Unload every loaded model in Unsloth Studio (frees the GPU). Prints how many."""
import json, os, urllib.request
p = json.load(open(os.path.expanduser("~/.pi/agent/models.json")))["providers"]["studio"]
base = p["baseUrl"].rstrip("/"); root = base.rsplit("/v1", 1)[0]; h = {"Authorization": "Bearer " + p["apiKey"], "Content-Type": "application/json"}
def call(url, body=None):
    return json.load(urllib.request.urlopen(urllib.request.Request(url, data=json.dumps(body).encode() if body is not None else None, headers=h), timeout=300))
local = {x.get("model_id"): x["id"] for x in call(root + "/api/models/local")["models"]}
loaded = [m["id"] for m in call(base + "/models")["data"] if m.get("loaded")]
for model in loaded:
    call(base + "/unload", {"model_path": local.get(model, model)})
print("unloaded", len(loaded))
