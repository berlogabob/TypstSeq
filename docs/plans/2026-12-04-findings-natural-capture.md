# Finding 2026-12-04: natural capture does not reach the systems it describes

Status: saved for later (user, 2026-12-04). Not scheduled.

## What the user expected

TyLog is sold as the smart move: the user types what happened in plain language
("Andrey took the DJI drone today", "drone came back") and it is recorded in the
system it concerns. No syntax, no second app.

## What happened (A24 / Mac, 2026-12-04 17:58-18:00)

Daily note `daily/2026/12/2026-12-04.typ`:

    /loan Andrey Dyakov take DJI drone today at 17:58
    - 18:00  /loan Drone recived back

Nothing reached OpenLabTwin. The office app still shows the drone out (one open
loan, qty 1, person 4) because the hand-out was made there and the return was
only written in TyLog.

## Why (the chain exists, four gaps break it)

Chain: sentence -> enrichment worker (Studio model) -> loan review card ->
accept -> loan task in the vault -> `tylog loans --jsonl` -> `tool/lab_bridge.py`
-> OpenLabTwin movement.

1. The worker had not read the new lines: last extraction of the note 15:42,
   lines written 17:58. It runs on a schedule, not on save.
2. The drone is not in TyLog: only tagged units (TL-xxxx) are exported as
   equipment notes; untagged items (DJI Phantom 3) are not, so nothing can
   resolve "DJI drone".
3. The bridge runs by hand: the 30-min LaunchAgent (W36.25) is built but off.
4. Every loan needs an accepted review card (deliberate guard; user to decide).

Also a framing error on our side: W36.27 listed the typed `/loan out X to Y`
command as one of the user's ways. It is a fallback for when the model is
unavailable; the grammar (`/loan out <equipment> to <person> [due <date>]`,
`/loan return <equipment>`, line must start with `/loan`) is not something a
user should learn.

## Same gap elsewhere (to check later)

GitHub mounts/connectors: writing "opened an issue about X" or "fixed #12" in a
note probably neither creates nor changes an issue. Any connector where TyLog
reads state but the user's sentences do not write it back has the same shape.
Audit every connector for the read-only/write-back direction before designing.

## Direction (not decided)

One system-level primitive, not per-connector patches: sentence -> extracted
action -> (optional) confirm -> connector write -> result chip on the line.
Candidates: export untagged items as equipment; extract soon after save;
bridge on automatically after the trial week; decide the accept step.
