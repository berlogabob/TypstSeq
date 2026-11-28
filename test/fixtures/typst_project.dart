/// A small Typst project: template with `draft`, two chapters, a bib.
/// Paths are relative to the project directory (where `main.typ` is).
const typstProjectFixture = <String, String>{
  'chapters/01-intro.typ': r'''#import "../template.typ": draft

= Introduction

Working memory has limits @hitch2005.

#draft[#lorem(900)]
''',
  'chapters/02-method.typ': r'''= Method

Second chapter text.
''',
  'main.typ': r'''#import "template.typ": thesis

#show: thesis.with(title: "Fixture thesis")

#include "chapters/01-intro.typ"
#include "chapters/02-method.typ"

#bibliography("references.bib", title: "References", style: "apa")
''',
  'references.bib': r'''@article{hitch2005,
  title = {Working memory in children},
  author = {Hitch, Graham},
  journal = {Journal of Child Psychology},
  year = {2005}
}
''',
  'template.typ': r'''#let thesis(title: none, body) = {
  set page(paper: "a4", margin: 25mm)
  set text(size: 12pt)
  page(align(center + horizon, text(16pt, weight: "bold", title)))
  body
}

// A note to self; hidden when compiled with `--input final=true`.
#let draft(body) = if sys.inputs.at("final", default: "false") != "true" {
  block(
    fill: luma(245),
    stroke: (left: 2pt + orange),
    inset: 6pt,
    width: 100%,
    text(size: 0.9em)[*Draft:* #body],
  )
}
''',
};
