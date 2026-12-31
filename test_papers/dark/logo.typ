// Makes logo.pdf, with the official program:
// typst compile --creation-timestamp 0 logo.typ
#set page(width: 170pt, height: 70pt, margin: 8pt)
#set align(horizon)
#stack(
  dir: ltr,
  spacing: 12pt,
  polygon(stroke: 3pt, (0pt, 40pt), (25pt, 0pt), (50pt, 40pt)),
  text(20pt, weight: "bold")[Atlas #text(rgb("#0b5fa5"))[Lab]],
)
