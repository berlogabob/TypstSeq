#!/bin/bash
# TyLog steps for /session:end (called with pre|post by the session plugin).
set -u
case "$1" in
  pre)
    graphify update . >/dev/null 2>&1 || echo "warn: graphify update failed"
    ;;
  post)
    # main and w59-heal mirror the working branch; fast-forward only.
    for b in main w59-heal; do
      git fetch -q origin "$b" 2>/dev/null
      if git merge-base --is-ancestor "origin/$b" HEAD; then
        git push -q origin "HEAD:$b" && echo "pushed: $b"
      else
        echo "STOP: origin/$b has commits not in HEAD; not pushed"; exit 1
      fi
    done
    ;;
esac
