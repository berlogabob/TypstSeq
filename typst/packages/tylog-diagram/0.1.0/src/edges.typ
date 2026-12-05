#import "geom.typ": clip-rect
#import "heads.typ": head-mark
#import "heads_crow.typ": crow-mark

#let draw-edge(e, by-id) = {
  let from-id = e.at("from")
  let to-id = e.at("to")

  if from-id == to-id or not (from-id in by-id) or not (to-id in by-id) {
    []
  } else {
    let from = by-id.at(from-id)
    let to = by-id.at(to-id)
    let cx1 = from.at("x") + from.at("w") / 2
    let cy1 = from.at("y") + from.at("h") / 2
    let cx2 = to.at("x") + to.at("w") / 2
    let cy2 = to.at("y") + to.at("h") / 2
    let start = clip-rect(cx1, cy1, from.at("w"), from.at("h"), cx2, cy2)
    let end = clip-rect(cx2, cy2, to.at("w"), to.at("h"), cx1, cy1)
    let x1 = start.at(0)
    let y1 = start.at(1)
    let x2 = end.at(0)
    let y2 = end.at(1)
    let dx = x2 - x1
    let dy = y2 - y1
    let angle = calc.atan2(dx, dy)
    let head = e.at("head", default: "none")
    let tail = e.at("tail", default: "none")
    let style = e.at("style", default: "solid")
    let dash = if style == "dashed" { "dashed" } else if style == "dotted" { "dotted" } else { "solid" }
    let stroke = (paint: rgb("#555555"), thickness: 1pt, dash: dash)
    let mark(kind, x, y, a) = {
      if kind.starts-with("crow-") or kind.starts-with("zero-") {
        crow-mark(kind, x, y, a)
      } else {
        head-mark(kind, x, y, a)
      }
    }
    let label = e.at("label", default: "")

    [
      #place(top + left)[#line(start: (x1 * 1pt, y1 * 1pt), end: (x2 * 1pt, y2 * 1pt), stroke: stroke)]
      #mark(head, x2, y2, angle)
      #mark(tail, x1, y1, angle + 180deg)
      #if label != "" {
        place(top + left, dx: (x1 + x2) / 2 * 1pt, dy: (y1 + y2) / 2 * 1pt)[
          #box(fill: white, inset: 2pt)[#label]
        ]
      }
    ]
  }
}
