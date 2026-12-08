# W71.2 check: platform builds start beside the tests; publishing waits for the tests.
import sys, yaml
jobs = yaml.safe_load(open(".github/workflows/release.yml"))["jobs"]
def needs(j):
    n = jobs[j].get("needs", [])
    return [n] if isinstance(n, str) else list(n)
bad = [j for j in ("android", "linux-appimage", "windows", "apple") if "test" in needs(j)]
if bad: sys.exit(f"FAIL: still wait for test: {bad}")
r = set(needs("release"))
want = {"test", "integration", "android", "linux-appimage", "windows", "apple"}
if not want <= r: sys.exit(f"FAIL: release must need {sorted(want - r)}")
print("PASS")
