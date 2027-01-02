// Makes the invented logo as a PDF, and as pictures, with the official program:
// typst compile --creation-timestamp 0 logo.typ
// typst compile --ppi 300 logo.typ logo.png
// typst compile --ppi 150 --input ink=white logo.typ logo-white.png
// typst compile --ppi 150 --input page=white logo.typ screenshot.png
// typst compile --ppi 150 --input ink=blend logo.typ blend.png
// cwebp -q 50 blend.png -o logo.webp
// logo.gif is logo.png made smaller, with 2 colours.
// logo-faint.png is the same in black, with every visible pixel at 59% (alpha 150).
// logo-grey.png is the logo at 150 ppi, saved by a small Python program as grey with
// transparency: two numbers per pixel, colour type 4 of PNG.
//
// The other pictures in this folder:
// poster.typ, window.typ and limit.typ say how to make theirs.
// logo.svg and chart.svg are typed by hand.
// landscape.png and photo.jpg come from test_papers/everything.
// landscape.gif and landscape.webp are landscape.png, converted with sips and with
// cwebp -lossless.
// faded.png is an invented photo from a small Python program: waves of colour with
// noise, completely visible in the middle and fading away towards the edges.
#let blend = gradient.linear(black, rgb("#0b5fa5"), rgb("#7a1f5c"))
#let inks = (black: black, white: white, blend: blend)
#let ink = inks.at(sys.inputs.at("ink", default: "black"))
#let paper = if sys.inputs.at("page", default: "") == "white" { white }
#set page(width: 170pt, height: 70pt, margin: 8pt, fill: paper)
#set text(ink)
#set align(horizon)
#stack(
  dir: ltr,
  spacing: 12pt,
  polygon(stroke: 3pt + ink, (0pt, 40pt), (25pt, 0pt), (50pt, 40pt)),
  text(20pt, weight: "bold")[Atlas #text(if ink == black { rgb("#0b5fa5") } else { ink })[Lab]],
)
