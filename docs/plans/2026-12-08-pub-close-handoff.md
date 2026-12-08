# 2026-12-08 handoff: public packages (Wave PUB) + W70.1

Released 0.37.0+201 (run 47954393743): Mac Quick Look extension inside TyLog-macos.zip, `tylog-cli-macos-arm64.tar.gz` (MCP without the repo; checksum and `initialize` verified from the release download), upsert_record, Wave 65 core. Tag v0.37.0+200 exists unpublished: it was cut on a red Wave 65 test-first commit.

TypstRAG v0.1.1: installs with `uvx --from git+https://github.com/berlogabob/TypstRAG typst-rag`; data dir = $TYPST_RAG_DATA_DIR, else the checkout's data/, else ~/.local/share/typst-rag.

Typst Universe: PR typst/packages#6619 (ragged-paper 0.1.0), #6620 (tylog 0.3.0) await human review. Fork branches live in berlogabob/packages (ragged-paper, tylog).

Open:
- PUB.7 answer Universe review comments.
- W70.2 release W70.1 (space after a mention picked at a line end; 4cc9e102) with the next batch.
- Quick Look: Finder space bar on the installed 0.37.0 not confirmed by the user yet; verified with qlmanage on a local build.

Lesson: never tag while a wave loop sits between a test-first commit and its implement step; run the core suite on the exact commit first.
