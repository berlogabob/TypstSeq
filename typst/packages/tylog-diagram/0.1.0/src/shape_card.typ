#let card-shape(n) = box(
  width: n.w * 1pt,
  height: n.h * 1pt,
  fill: if n.color == none { white } else { rgb(n.color).lighten(70%) },
  stroke: (paint: rgb("#888888"), thickness: 0.8pt),
  radius: 6pt,
  inset: 6pt,
  clip: true,
)[
  #text(weight: "bold")[#n.title]\
  #text(size: 9pt, fill: rgb("#777777"))[#n.at("body", default: "")]
]
