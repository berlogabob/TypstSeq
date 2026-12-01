#!/bin/bash
# Gate for W55.3: the token exporter analyzes clean, writes the file, and its check mode passes.
set -u
cd "$(dirname "$0")/../../.." || exit 1
bash tool/disk_guard.sh || { echo "FAIL: disk guard"; exit 1; }
flutter analyze tool/export_design_tokens_test.dart || exit 1
WRITE_TOKENS=1 flutter test tool/export_design_tokens_test.dart || exit 1
uv run --no-project python -I - <<'EOF' || exit 1
import json, re, sys
d = json.load(open('design/tokens/tokens.json', encoding='utf-8'))
assert d['$schema'] == 'tylog-tokens/1', d.get('$schema')
assert len(d['palette']) == 32, len(d['palette'])
assert len(d['type']) == 15, len(d['type'])
for name, v in d['palette'].items():
    for mode in ('light', 'dark'):
        assert re.fullmatch(r'#[0-9A-F]{6}([0-9A-F]{2})?', v[mode]), (name, v)
for name, v in d['type'].items():
    assert v.get('size', 0) > 0 and 'weight' in v, (name, v)
assert d['spacing'] == {'s4': 4, 's8': 8, 's12': 12, 's16': 16, 's24': 24, 'editorInset': 18}, d['spacing']
assert d['radius'] == {'small': 6, 'medium': 12, 'large': 20}, d['radius']
assert d['size'] == {'minTapTarget': 48}, d['size']
print('ok: tokens.json', len(d['palette']), 'palette,', len(d['type']), 'type')
EOF
flutter test tool/export_design_tokens_test.dart
