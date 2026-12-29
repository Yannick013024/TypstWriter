// A complete paper with generated content, to compare with the official program.
#set document(title: "Everything together", author: "Test Student")
#set page(paper: "a4", numbering: "1 / 1", header: context [
  _Everything together_ #h(1fr) #counter(page).display()
])
#set text(lang: "nl", size: 11pt)
#set par(justify: true, first-line-indent: 1em)
#set heading(numbering: "1.1")
#show link: underline

#page(header: none, numbering: none, align(center + horizon)[
  #text(24pt)[*Everything together*] \
  #v(1em)
  Één café, naïeve reünie: "aanhalingstekens" en 's avonds
  #v(2em)
  #image("glass.png", width: 3cm)
])

#outline()
#pagebreak()

= Inleiding
#lorem(90)

De som is $sum_(k=1)^n k = (n(n+1))/2$, en in een regel op zichzelf:
#math.equation(
  block: true,
  numbering: "(1)",
  $ integral_0^infinity e^(-x^2) dif x = sqrt(pi)/2 quad mat(1, 2; 3, 4) vec(x, y) = cases(a &"als" x > 0, b &"anders") $,
) <gauss>

Zie @gauss en #link("https://example.com")[een voorbeeld].

#include "chapters/method.typ"

= Resultaten
#let rows = csv("figures.csv")
#figure(
  table(
    columns: (2fr, 1fr, 1fr),
    fill: (_, row) => if row == 0 { rgb("#dde8ff") } else if calc.even(row) { luma(240) },
    align: (left, right, right),
    table.header(..rows.first().map(strong)),
    ..rows.slice(1).flatten(),
  ),
  caption: [Huishoudens per dorp.],
) <villages>

@villages toont de aantallen.

#columns(2)[
  #lorem(80)

  ```python
  def count(villages):
      return sum(v.households for v in villages)  # één regel
  ```
]

#figure(image("drawing.svg", width: 70%), caption: [Een tekening met een foto erin.])

#grid(
  columns: 3,
  gutter: 1em,
  rotate(12deg, image("landscape.png", width: 3cm)),
  box(clip: true, radius: 8pt, image("photo.jpg", width: 3cm)),
  rect(width: 3cm, height: 2cm, fill: gradient.linear(red, blue, angle: 30deg), stroke: 2pt + green),
  circle(radius: 1cm, fill: rgb(0, 100, 200, 40%), stroke: (dash: "dashed")),
  polygon(fill: tiling(size: (6pt, 6pt), circle(radius: 2pt, fill: orange)), (0pt, 0pt), (3cm, 0pt), (1cm, 2cm)),
  text(fill: gradient.radial(yellow, purple), 30pt)[Kleur],
)

#bibliography("sources.bib", style: "chicago-author-date")
