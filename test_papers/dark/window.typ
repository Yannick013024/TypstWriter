// Imitates a screenshot of a window with its transparent shadow, with the
// official program:
// typst compile window.typ
#set page(width: 200pt, height: 140pt, margin: 20pt, fill: none)
#set text(9pt)
#for step in range(16) {
  let size = 16pt - step * 1pt
  place(dx: -size, dy: 3pt - size, rect(
    width: 100% + 2 * size,
    height: 100% + 2 * size,
    radius: 6pt + size,
    fill: black.transparentize(97%),
  ))
}
#block(width: 100%, height: 100%, radius: 6pt, clip: true, fill: white)[
  #block(width: 100%, height: 16pt, fill: luma(225), inset: 5pt, below: 8pt, stack(
    dir: ltr,
    spacing: 4pt,
    ..(red, orange, green).map(colour => circle(radius: 3pt, fill: colour)),
  ))
  #pad(x: 10pt)[
    *Field notes* \
    Three villages, two rivers and one long summer.
    #rect(width: 60pt, height: 14pt, radius: 3pt, fill: rgb("#0b5fa5"), align(center + horizon, text(white)[Save]))
  ]
]
