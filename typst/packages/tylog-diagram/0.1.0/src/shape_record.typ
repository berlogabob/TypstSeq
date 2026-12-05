#let record-shape(n) = box(
  width: n.w * 1pt,
  height: n.h * 1pt,
  stroke: (paint: rgb("#888888"), thickness: 0.8pt),
  inset: 0pt,
  clip: true,
)[
  #block(width: 100%, height: 24pt, fill: if n.color == none { luma(235) } else { rgb(n.color).lighten(70%) }, inset: 4pt)[
    #align(center + horizon)[#text(weight: "bold")[#n.title]]
  ]
  #for (i, row) in n.rows.enumerate() {
    if i in n.sections {
      line(length: (n.w - 8) * 1pt, stroke: (paint: rgb("#888888"), thickness: 0.4pt))
    }
    box(width: 100%, inset: (x: 4pt, y: 1pt))[#row]
    linebreak()
  }
]
