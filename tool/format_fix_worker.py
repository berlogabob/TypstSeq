"""Propose one-line fixes for Typst compile errors without editing notes."""


def propose_fixes(vault, chat=None, limit=5, now=None):
    """Asks the vault's configured model for a one-line fix of each Typst compile
    error that the newest health report (`_system/health/YYYY-MM-DD.json`) lists
    with an int `line` and a str `message` and that has no scripted fix (no other
    issue on the same path with a non-null `fix`). Writes one proposal per note to
    `_system/format/proposals/<sha1 hex of the note path>.json`; returns how many
    it wrote. Never edits a note. `chat(messages) -> (reply, model, connection)`
    defaults to `enrich_worker.make_chat(task, connections)` over `tasks.format`
    of `_system/settings/ai.json`; without a `tasks.format` entry it returns 0
    and never calls chat (nothing leaves the machine unless the user set this up)."""
    raise NotImplementedError
