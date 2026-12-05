#import "shape_card.typ": card-shape
#import "shape_record.typ": record-shape
#import "shape_person.typ": person-shape

#let draw-node(n) = {
  if n.shape == "point" {
    []
  } else {
    let shape = if n.shape == "record" {
      record-shape(n)
    } else if n.shape == "person" {
      person-shape(n)
    } else if n.shape == "text" {
      box(width: n.w * 1pt, height: n.h * 1pt)[#n.title]
    } else {
      card-shape(n)
    }
    place(top + left, dx: n.x * 1pt, dy: n.y * 1pt, shape)
  }
}
