#import "/_system/tylog.typ" as tylog

#show: tylog.note.with(
  id: "md-0123456789abcdef",
  title: "Example article",
  kind: "article",
  date: "2026-11-29",
  tags: ("example",),
  aliases: (),
  project: none,
  properties: ("source": "example.com", "status": "unread",),
)

= Example article

Body text of the article.

// tylog:auto-related
== Related
- #tylog.ref-note("md-aaaa")[Other Note]
- #tylog.ref-note("md-bbbb")[Third Note]
