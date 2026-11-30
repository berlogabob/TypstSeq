#!/bin/bash
# Wave 48: run tasks one by one with local coding models and gate each result.
# Usage: tool/w48_loop.sh [--dry-run] [--only ID]
set -u

cd "$(dirname "$0")/.." || exit 1

TASKS="docs/plans/w48/tasks.tsv"
ACTIVITY="docs/plans/activity-plan.md"
RUNS="docs/plans/w48-runs.tsv"
LOGDIR=".w48-logs"

if [ ! -f "$TASKS" ]; then
  echo "missing $TASKS" >&2
  exit 1
fi

mkdir -p "$LOGDIR"

DRY=0
ONLY=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --dry-run) DRY=1 ;;
    --only) ONLY="${2-}"; shift ;;
    --only=*) ONLY="${1#--only=}" ;;
    *) echo "unknown arg: $1" >&2; exit 1 ;;
  esac
  shift
done

in_snap() {
  [ -z "$snap" ] && return 1
  printf '%s\n' "$snap" | grep -Fxq -- "$1"
}

in_files() {
  local f
  local IFS=','
  for f in $files; do
    [ "$1" = "$f" ] && return 0
  done
  return 1
}

append_run() {
  local f="$1" model="$2" start="$3" minutes="$4" chg="$5" oos="$6" res="$7" att="$8"
  if [ ! -f "$RUNS" ]; then
    printf 'task\tmodel\tstart\tminutes\tfiles\tout_of_scope\tgate\tattempt\n' > "$RUNS"
  fi
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$f" "$model" "$start" "$minutes" "$chg" "$oos" "$res" "$att" >> "$RUNS"
}

restore_allowed() {
  local f="$1" p
  local oldifs=$IFS
  IFS=','
  for p in $f; do
    if git ls-files --error-unmatch -- "$p" >/dev/null 2>&1; then
      git checkout -- "$p" 2>/dev/null || true
    else
      rm -f "$p"
    fi
  done
  IFS=$oldifs
}

is_open() {
  local id="$1" line
  local prefix="- [ ] ${id} "
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in
      "$prefix"*) return 0 ;;
    esac
  done < "$ACTIVITY"
  return 1
}

process_task() {
  local id="$1" worker="$2" files="$3" brief="$4" gate="$5" expect="$6"
  local curworker="$worker"
  local attempt=1 success=0 model
  if [ "$curworker" = ornith ]; then model="ornith35b"; else model="luna"; fi

  if [ "$DRY" -eq 1 ]; then
    printf '%s  %s  %s  %s\n' "$id" "$worker" "$expect" "$gate"
    return
  fi

  if [ "$worker" = claude ]; then
    echo "STOP: $id needs Claude"
    exit 3
  fi

  local oldifs=$IFS
  while [ "$attempt" -le 2 ]; do
    local start_epoch start_hm tools newfile
    start_epoch=$(date +%s)
    start_hm=$(date +%H:%M)

    local snap now
    # -uall: list files inside new folders, else a new test/w48/ shows as one dir and gets removed
    snap="$(git status --porcelain -uall | cut -c4- | sort)"

    newfile=0
    local f
    IFS=','
    for f in $files; do
      [ ! -e "$f" ] && newfile=1
    done
    IFS=$oldifs
    if [ "$newfile" -eq 1 ]; then tools="read,edit,write,ls,grep"; else tools="read,edit,ls,grep"; fi

    local prompt
    prompt="$(cat -- "$brief")
Only change these files: $files. Create no other files. Do not commit. Do not run flutter."
    if [ "$attempt" -eq 2 ]; then
      local prevlog=""
      if [ -f "$LOGDIR/$id-$curworker-a$((attempt-1)).gate" ]; then
        prevlog="$(cat "$LOGDIR/$id-$curworker-a$((attempt-1)).gate")"
      fi
      prompt="$prompt
The previous attempt failed this check: $gate

$(printf '%s\n' "$prevlog" | tail -n 40)"
    fi

    local out="$LOGDIR/$id-$curworker-a$attempt.out"
    if [ "$curworker" = ornith ]; then
      PI_PROVIDER=studio PI_MODEL=ollama/ornith-1.5:35b PI_VERIFY='' PI_CHECKPOINT=0 PI_MAX_ITERS=1 PI_TIMEOUT=1200 PI_TOOLS="$tools" \
        ~/.claude/skills/pi-delegate/scripts/pi-run.sh "$prompt" < /dev/null > "$out" 2>&1
    else
      perl -e 'alarm shift; exec @ARGV' 1200 codex exec -m gpt-6-luna -s workspace-write -C "$PWD" "$prompt" < /dev/null > "$out" 2>&1
    fi

    if [ "$curworker" = luna ]; then
      if grep -iE 'usage limit|rate limit|quota' "$out" >/dev/null 2>&1; then
        local changed="" qnow qmin
        qnow="$(git status --porcelain -uall | cut -c4- | sort)"
        IFS=','
        for f in $files; do
          if [ -n "$qnow" ] && printf '%s\n' "$qnow" | grep -Fxq -- "$f" && ! in_snap "$f"; then
            if [ -z "$changed" ]; then changed="$f"; else changed="$changed,$f"; fi
          fi
        done
        IFS=$oldifs
        qmin=$(( ( $(date +%s) - start_epoch ) / 60 ))
        append_run "$id" "$model" "$start_hm" "$qmin" "$changed" 0 QUOTA "$attempt"
        echo "QUOTA: $id"
        exit 4
      fi
    fi

    now="$(git status --porcelain -uall | cut -c4- | sort)"
    local oos=0 p
    if [ -n "$now" ]; then
      while IFS= read -r p; do
        [ -z "$p" ] && continue
        in_snap "$p" && continue
        if in_files "$p"; then continue; fi
        if git ls-files --error-unmatch -- "$p" >/dev/null 2>&1; then
          git checkout -- "$p" 2>/dev/null || true
        else
          rm -rf "$p"
        fi
        oos=$((oos + 1))
      done <<NOW
$now
NOW
    fi

    local gatefile="$LOGDIR/$id-$curworker-a$attempt.gate"
    nice -n 10 bash -c "$gate" > "$gatefile" 2>&1
    local gate_rc=$?

    local changed=""
    IFS=','
    if [ -n "$now" ]; then
      # an allowed file dirty from attempt 1 is in the attempt-2 snapshot, so don't filter by snap
      for f in $files; do
        if printf '%s\n' "$now" | grep -Fxq -- "$f"; then
          if [ -z "$changed" ]; then changed="$f"; else changed="$changed,$f"; fi
        fi
      done
    fi
    IFS=$oldifs

    local min=$(( ( $(date +%s) - start_epoch ) / 60 ))

    local result
    if [ "$expect" = pass ]; then
      if [ "$gate_rc" -eq 0 ]; then result="pass"; else result="fail"; fi
    else
      if [ "$gate_rc" -ne 0 ]; then result="pass"; else result="fail"; fi
    fi

    append_run "$id" "$model" "$start_hm" "$min" "$changed" "$oos" "$result" "$attempt"
    echo "$id $curworker a$attempt $result ${min}m oos=$oos"

    if [ "$result" = pass ]; then
      success=1
      local meta=" ($model, $min min, attempt $attempt)"
      awk -v id="$id" -v meta="$meta" '
        index($0, "- [ ] " id " ") == 1 { sub(/\[ \]/, "[x]"); $0 = $0 meta }
        { print }
      ' "$ACTIVITY" > "$ACTIVITY.tmp" && mv "$ACTIVITY.tmp" "$ACTIVITY"

      local prefix="- [x] ${id} "
      local title_line title
      title_line="$(grep -m1 -F -- "$prefix" "$ACTIVITY")"
      title="${title_line#"$prefix"}"
      title="${title:0:60}"

      git add -- ${changed//,/ } docs/plans/activity-plan.md docs/plans/w48-runs.tsv
      git commit -q -m "$id: $title" -m "Worker: $model, attempt $attempt. Gate: $gate" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
      break
    fi

    if [ "$attempt" -eq 2 ]; then
      if [ "$curworker" = ornith ]; then
        restore_allowed "$files"
        curworker="luna"
        model="luna"
        attempt=1
        continue
      else
        echo "BLOCKED: $id"
        exit 2
      fi
    fi
    attempt=$((attempt + 1))
  done

  IFS=$oldifs
}

header_seen=0
while IFS= read -r line || [ -n "$line" ]; do
  case "$line" in
    '#'*|'') continue ;;
  esac
  if [ "$header_seen" -eq 0 ]; then
    header_seen=1
    continue
  fi
  IFS=$'\t' read -r id worker files brief gate expect <<TSV
$line
TSV
  expect=${expect%$'\r'}
  if [ -n "$ONLY" ] && [ "$id" != "$ONLY" ]; then continue; fi
  if [ -z "$ONLY" ] && ! is_open "$id"; then continue; fi
  process_task "$id" "$worker" "$files" "$brief" "$gate" "$expect"
done < "$TASKS"

exit 0
