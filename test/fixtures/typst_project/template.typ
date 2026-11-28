#let thesis(title: none, body) = {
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
