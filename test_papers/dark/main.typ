// A paper to judge the dark page, with generated content. The letters A1 to A9
// are the difficult cases in validation.md of the window phase.
#set document(title: "The dark page", author: "Test Student")
#set page(paper: "a4", numbering: "1")
#set text(size: 11pt)
#set heading(numbering: "1.1")

#set page(background: rotate(-35deg, text(110pt, fill: luma(225))[*DRAFT*]))

= Text and formulas

Trade between the villages grew after the first harvest @field. #lorem(45)

Black text, *bold*, _italic_ and a formula $x = (-b plus.minus sqrt(b^2 - 4 a c)) / (2 a)$ in a line. On its own line:
$ integral_0^infinity e^(-x^2) dif x = sqrt(pi) / 2, quad
  mat(1, 2; 3, 4) vec(x, y) = cases(a &"if" x > 0, b &"otherwise") $

#let sample(name, colour) = text(colour)[#name: the river divides the two villages.]
#grid(
  columns: (1fr, 1fr),
  row-gutter: 8pt,
  sample("blue", blue), sample("maroon", maroon),
  sample("purple", purple), sample("green", green),
  sample("red", red), sample("orange", orange),
  sample("navy", navy), sample("eastern", eastern),
  sample("gray", gray), sample("luma(130)", luma(130)),
)

A link: #link("https://example.com", underline(text(blue)[an example])), a footnote#footnote[With a line above it.], #highlight[a highlight], #highlight(fill: rgb("#c8f0c8"))[a green one], #strike[a mistake], and `code in a line`.

#block(fill: luma(240), inset: 8pt, radius: 4pt, width: 100%)[
  ```python
  def count(villages):
      # Only villages with people
      return sum(v.people for v in villages if v.people > 0)
  ```
]

#figure(
  table(
    columns: (2fr, 1fr, 1fr, 1fr),
    fill: (column, row) => if row == 0 { navy } else if row == 3 { black }
      else if calc.odd(row) { rgb("#dde8ff") },
    table.header(..([Village], [2021], [2022], [2023]).map(cell => text(white, strong(cell)))),
    [Noordhoek], [120], [134], [150],
    [Zuidveen], [80], [75], [91],
    ..([Westerdorp], [64], [#text(blue)[68]], [70]).map(cell => text(white, cell)),
    [Oosterwijk], [#text(red)[−12]], [#text(green.darken(30%))[+8]], [31],
  ),
  caption: [People per village.],
)

#set page(background: none)
#pagebreak()

= Drawings made in Typst

#let arrow(length) = box(width: length, height: 10pt, {
  place(horizon, line(length: length - 8pt))
  place(horizon + right, polygon(fill: black, (0pt, 0pt), (10pt, 5pt), (0pt, 10pt)))
})
#grid(
  columns: 3,
  gutter: 14pt,
  align: horizon,
  arrow(110pt),
  line(length: 110pt, stroke: (dash: "dashed")),
  stack(dir: ltr, spacing: 10pt, ..range(6).map(i => circle(radius: 2pt + i * 1pt, fill: black))),
  rect(width: 110pt, height: 40pt, fill: gradient.linear(white, black)),
  rect(width: 110pt, height: 40pt, fill: gradient.linear(..color.map.viridis)),
  circle(radius: 25pt, fill: gradient.radial(yellow, red)),
  rect(width: 110pt, height: 40pt, stroke: 2pt + blue, fill: aqua),
  rect(width: 110pt, height: 40pt, fill: tiling(size: (8pt, 8pt), place(line(end: (8pt, 8pt), stroke: teal)))),
  text(30pt, gradient.linear(red, blue))[Colours],
)

= Photos keep their colours

#grid(
  columns: 3,
  gutter: 12pt,
  align: center + horizon,
  image("landscape.png", width: 105pt),
  rotate(12deg, image("landscape.png", width: 95pt)),
  box(clip: true, radius: 8pt, image("photo.jpg", width: 105pt)),
  [PNG], [PNG, rotated], [JPG, round corners],
  image("landscape.gif", width: 105pt),
  image("landscape.webp", width: 105pt),
  image("faded.png", width: 80pt),
  [GIF], [WebP], [PNG, half transparent],
)

= Drawings as a file

#grid(
  columns: 2,
  gutter: 12pt,
  align: center + horizon,
  image("logo.svg", width: 170pt),
  image("logo.pdf", width: 170pt),
  [SVG], [PDF],
  image("chart.svg", width: 190pt),
  rotate(-10deg, image("logo.png", width: 105pt)),
  [SVG with a white background], [Logo as PNG, rotated],
  image("poster.svg", width: 190pt),
  image("screenshot.png", width: 170pt),
  [SVG with a photo], [PNG with a white background],
)

#set page(fill: rgb("#fffbe6"))
= A page with its own colour
#lorem(60)

#rect(fill: white, inset: 10pt)[White on this page is the ordinary paper.]

#set page(fill: none)
= A page without a colour
#lorem(60)

#bibliography(bytes(
  "@book{field, title={Fields and villages}, author={Example, Anna}, date={2020}, publisher={Test Press}}",
))
