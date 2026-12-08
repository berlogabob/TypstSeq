// tylog-theme-version: 3
#let document(body) = {
  if "tylog-page-width" in sys.inputs {
    set page(width: float(sys.inputs.at("tylog-page-width")) * 1pt, height: auto, margin: 12pt)
    set text(font: "Libertinus Serif", size: 11pt)
    context {
    set heading(numbering: if query(<tylog-note>).any(it => it.value.at("kind", default: none) == "daily") { none } else { "1.1" })
    show link: it => underline(text(fill: rgb("#1a56c4"), it))
    body
    }
  } else {
    set page(paper: sys.inputs.at("tylog-paper", default: "a4"), margin: 2cm)
    set text(font: "Libertinus Serif", size: 11pt)
    context {
    set heading(numbering: if query(<tylog-note>).any(it => it.value.at("kind", default: none) == "daily") { none } else { "1.1" })
    show link: it => underline(text(fill: rgb("#1a56c4"), it))
    body
    }
  }
}

