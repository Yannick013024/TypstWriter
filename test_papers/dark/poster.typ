// Makes a drawing with a photo inside, with the official program:
// typst compile --creation-timestamp 0 poster.typ
// typst compile poster.typ poster.svg
#set page(width: 200pt, height: 100pt, margin: 10pt, fill: none)
#set text(20pt)
#grid(
  columns: 2,
  gutter: 10pt,
  image("landscape.png", width: 85pt), align(horizon)[Poster #line(length: 100%)],
)
