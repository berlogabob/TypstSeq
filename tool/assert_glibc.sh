#!/usr/bin/env bash
# Fails if any ELF file in a Linux bundle needs a newer glibc than the given
# version. A build on a newer runner silently raises the minimum, and the app
# then will not start on older distros (MX Linux, Debian 12).
# Usage: tool/assert_glibc.sh <bundle-dir> <max-glibc-version>
set -euo pipefail
dir=${1:?bundle dir}
max=${2:?max glibc version}
bad=0
while IFS= read -r -d '' f; do
  head -c 4 "$f" | LC_ALL=C grep -qa '^.ELF' || continue
  need=$(objdump -T "$f" 2>/dev/null | grep -oE 'GLIBC_[0-9]+(\.[0-9]+)+' | sed 's/GLIBC_//' | sort -uV | tail -1 || true)
  [ -z "$need" ] && continue
  if [ "$(printf '%s\n%s\n' "$need" "$max" | sort -V | tail -1)" != "$max" ]; then
    echo "::error::$f needs glibc $need (max $max)"
    bad=1
  fi
done < <(find "$dir" -type f -print0)
[ "$bad" = 0 ] && echo "All ELF files in $dir need glibc $max or older."
exit "$bad"
