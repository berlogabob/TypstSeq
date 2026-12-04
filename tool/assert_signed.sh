#!/bin/sh
# Fails unless the APK is signed with TyLog's release certificate (#46).
#
# Same shape as assert_source_built.sh: a build signed with the wrong key goes
# green, installs on a clean phone and launches, but cannot update an existing
# install (Android refuses a different signer), so users would be stuck.
#
# Usage: tool/assert_signed.sh <apk>
set -eu

expected=acde2cbfcfc98f4a39319703f4f6707c3c612abe9b6c2460a204b0c07fc5f4d7
apk="${1:?usage: $0 <apk>}"

sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Library/Android/sdk}}"
apksigner=$(ls -d "$sdk"/build-tools/*/apksigner 2>/dev/null | sort -V | tail -1)
if [ -z "$apksigner" ]; then
  echo "FAIL: apksigner not found under $sdk/build-tools" >&2
  exit 1
fi

actual=$("$apksigner" verify --print-certs "$apk" 2>/dev/null |
  sed -n 's/^Signer #1 certificate SHA-256 digest: //p')
if [ "$actual" != "$expected" ]; then
  echo "FAIL: $apk is signed with '${actual:-nothing}', expected the release key $expected" >&2
  exit 1
fi
echo "ok: $apk carries the release certificate"
