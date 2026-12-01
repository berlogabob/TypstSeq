#!/bin/bash
# Gate for W55.15: core model tests, then the app still builds and its table tests pass.
set -u
cd "$(dirname "$0")/../../.." || exit 1
bash tool/w55_gate.sh core test/table/table_data_test.dart || exit 1
bash tool/w55_gate.sh app test/w49/row_page_test.dart
