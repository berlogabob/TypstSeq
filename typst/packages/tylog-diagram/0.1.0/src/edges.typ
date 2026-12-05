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
        context {
          let b = box(fill: white, inset: 2pt)[#label]
          let m = measure(b)
          let w = m.width / 1pt
          let h = m.height / 1pt
          let len = calc.sqrt(dx * dx + dy * dy)
          let ux = if len == 0 { 1 } else { dx / len }
          let uy = if len == 0 { 0 } else { dy / len }
          // extent of the label box along the line direction
          let along = calc.abs(ux) * w + calc.abs(uy) * h
          let across = calc.abs(uy) * w + calc.abs(ux) * h
          // midpoint of the visible segment between the card borders; a segment
          // shorter than the label puts the label beside the line, stepped along
          // the perpendicular (pointing up, left on a vertical line) until its box
          // clears both cards
          let (nx, ny) = if ux > 0 { (uy, -ux) } else { (-uy, ux) }
          let mx = (x1 + x2) / 2
          let my = (y1 + y2) / 2
          let hits(c, lx, ly) = (
            lx + w / 2 > c.at("x") and lx - w / 2 < c.at("x") + c.at("w")
              and ly + h / 2 > c.at("y") and ly - h / 2 < c.at("y") + c.at("h")
          )
          let off = 0
          if len < along + 4 {
            off = across / 2 + 2
            while off < 600 and (hits(from, mx + nx * off, my + ny * off) or hits(to, mx + nx * off, my + ny * off)) {
              off += 4
            }
          }
          place(top + left, dx: (mx + nx * off - w / 2) * 1pt, dy: (my + ny * off - h / 2) * 1pt, b)
        }
      }
    ]
  }
}
