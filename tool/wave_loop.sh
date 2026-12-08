#!/bin/bash
# Run a wave's tasks one by one with cheap coding models and gate each result.
# Usage: tool/wave_loop.sh <wave> [--dry-run] [--only ID]
# Workers: ornith / flint (Studio, pi), luna (codex gpt-6-luna), terra (codex gpt-6.1-terra), claude and sonnet (stop: done outside the loop).
# A failed task (2 attempts) escalates ornith|flint -> luna -> terra -> BLOCKED (exit 2).
# The task list is re-read after every task, so rows added mid-run are picked up.
# Exit: 0 all done, 1 preflight failed, 2 blocked, 3 a claude or sonnet task is next, 4 codex quota, 5 disk low.
# WAVE_TIMEOUT (s, default 1200) caps one attempt; a capped attempt is logged as gate STUCK.
set -u

cd "$(dirname "$0")/.." || exit 1

WAVE="${1:?usage: tool/wave_loop.sh <wave> [--dry-run] [--only ID]}"
shift
TASKS="docs/plans/w$WAVE/tasks.tsv"
ACTIVITY="docs/plans/activity-plan.md"
RUNS="docs/plans/w$WAVE-runs.tsv"
LOGDIR=".w$WAVE-logs"

model_for() {
  case "$1" in
    ornith) echo ornith35b ;;
    flint) echo flint-v1.1 ;;
    luna) echo gpt-6-luna ;;
    terra) echo gpt-6.1-terra ;;
    *) echo "$1" ;;
  esac
}

next_worker() {
  case "$1" in
    ornith|flint) echo luna ;;
    luna) echo terra ;;
    *) echo "" ;;
  esac
}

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
  model="$(model_for "$curworker")"

  if [ "$DRY" -eq 1 ]; then
    printf '%s  %s  %s  %s\n' "$id" "$worker" "$expect" "$gate"
    return
  fi

  if [ "$worker" = claude ] || [ "$worker" = sonnet ]; then
    echo "STOP: $id needs $worker"
    exit 3
  fi

  local oldifs=$IFS
  while [ "$attempt" -le 2 ]; do
    local start_epoch start_hm tools newfile
    start_epoch=$(date +%s)
    start_hm=$(date +%H:%M)

    local snap now
    # -uall: list files inside new folders, else a new test dir shows as one entry and gets removed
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
    local pitfalls=""
    [ -f "docs/plans/w$WAVE/pitfalls.md" ] && pitfalls="$(cat -- "docs/plans/w$WAVE/pitfalls.md")"
    prompt="$(cat -- "$brief")
$pitfalls
Only change these files: $files. Create no other files. Do not commit. Do not run flutter."
    # Local models get a short self-contained prompt: no "read these docs first", no pitfalls file,
    # or they spend the whole time exploring (W64 duel, FlowGroove 2026-12-05).
    if [ "$curworker" = ornith ] || [ "$curworker" = flint ]; then
      prompt="$(grep -v -E '^Read `docs/plans/.*first' -- "$brief")
Do not explore the repo or read other docs: everything you need is above. Write the files now.
Only change these files: $files. Create no other files. Do not commit. Do not run flutter."
    fi
    # flint (reasoning model) writes the file early, then re-reads until the time cap (FlowGroove 2026-12-05).
    [ "$curworker" = flint ] && prompt="$prompt
Stop as soon as the files are written. Do not re-read or re-check them; the gate runs outside. Edit only the allowed files."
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
    local tmo="${WAVE_TIMEOUT:-1200}"
    if [ "$curworker" = ornith ] || [ "$curworker" = flint ]; then
      local pimodel=ollama/ornith-1.5:35b
      local variant=""
      # user 2026-12-07: flint runs as the XXS quant, not the default Q4
      [ "$curworker" = flint ] && pimodel=unsloth/flint-v1.1-GGUF && variant=UD-IQ2_XXS
      python3 tool/studio_ensure.py "$pimodel" 65536 $variant >/dev/null 2>&1 || echo "WARN: could not load $pimodel on Studio"
      PI_PROVIDER=studio PI_MODEL="$pimodel" PI_VERIFY='' PI_CHECKPOINT=0 PI_MAX_ITERS=1 PI_TIMEOUT="${WAVE_PI_TIMEOUT:-$([ "$curworker" = flint ] && echo 540 || echo "$tmo")}" PI_TOOLS="$tools" \
        ~/.claude/skills/pi-delegate/scripts/pi-run.sh "$prompt" < /dev/null > "$out" 2>&1
    else
      perl -e 'alarm shift; exec @ARGV' "$tmo" codex exec -m "$model" -s workspace-write -C "$PWD" "$prompt" < /dev/null > "$out" 2>&1
    fi

    local worker_secs=$(( $(date +%s) - start_epoch ))
    if [ "$curworker" != ornith ] && [ "$curworker" != flint ]; then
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
    if [ "$worker_secs" -ge "$((tmo - 5))" ]; then
      result="stuck"
    elif [ -z "$changed" ]; then
      # W71: a worker that edits nothing must not pass on a gate of already-green tests (W65.5b was ticked empty)
      result="fail"
      echo "FAIL: the worker changed none of the allowed files" >> "$gatefile"
    elif [ "$expect" = pass ]; then
      if [ "$gate_rc" -eq 0 ]; then result="pass"; else result="fail"; fi
    else
      if [ "$gate_rc" -ne 0 ]; then result="pass"; else result="fail"; fi
    fi

    append_run "$id" "$model" "$start_hm" "$min" "$changed" "$oos" "$(printf %s "$result" | sed 's/^stuck$/STUCK/')" "$attempt"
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

      git add -- ${changed//,/ } "$ACTIVITY" "$RUNS"
      git commit -q -m "$id: $title" -m "Worker: $model, attempt $attempt. Gate: $gate" -m "${WAVE_TRAILER:-Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>}"
      break
    fi

    if [ "$attempt" -eq 2 ]; then
      local nxt
      nxt="$(next_worker "$curworker")"
      if [ -n "$nxt" ]; then
        restore_allowed "$files"
        curworker="$nxt"
        model="$(model_for "$nxt")"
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

# First open task in file order (or the --only task), as one TSV line.
next_task() {
  local line header_seen=0 id rest
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in
      '#'*|'') continue ;;
    esac
    if [ "$header_seen" -eq 0 ]; then header_seen=1; continue; fi
    id="${line%%$'\t'*}"
    if [ -n "$ONLY" ]; then
      [ "$id" = "$ONLY" ] && { printf '%s\n' "$line"; return 0; }
      continue
    fi
    case " $DONE_IDS " in *" $id "*) continue ;; esac
    # WAVE_SKIP=ID,ID leaves rows open for a later run (e.g. they need another lane's work first).
    case ",${WAVE_SKIP:-}," in *",$id,"*) continue ;; esac
    # WAVE_WORKERS=luna,terra runs only rows of those workers (others wait for a later run).
    if [ -n "${WAVE_WORKERS:-}" ]; then
      local w="${line#*$'\t'}"; w="${w%%$'\t'*}"
      case ",$WAVE_WORKERS," in *",$w,"*) ;; *) continue ;; esac
    fi
    is_open "$id" && { printf '%s\n' "$line"; return 0; }
  done < "$TASKS"
  return 1
}

# A wave may bring its own checks of the task table (duplicate ids, briefs that
# defer work without a plan line, ...); they run before the first task.
if [ "$DRY" -eq 0 ] && [ -f "tool/w${WAVE}_preflight.sh" ]; then
  bash "tool/w${WAVE}_preflight.sh" || exit 1
fi

DONE_IDS=""
while line="$(next_task)"; do
  IFS=$'\t' read -r id worker files brief gate expect <<TSV
$line
TSV
  expect=${expect%$'\r'}
  if [ "$DRY" -eq 1 ]; then
    printf '%s  %s  %s  %s\n' "$id" "$worker" "$expect" "$gate"
    DONE_IDS="$DONE_IDS $id"
    continue
  fi
  # The Mac reboots when the disk fills: hold below 15 GB, stop below 10 GB.
  if ! bash tool/disk_guard.sh; then echo "DISK: low free space before $id"; exit 5; fi
  process_task "$id" "$worker" "$files" "$brief" "$gate" "$expect"
  # A pass that failed to tick its line must not loop forever.
  DONE_IDS="$DONE_IDS $id"
  [ -n "$ONLY" ] && break
done

exit 0
