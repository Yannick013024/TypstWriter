// Two pictures of 100 by 100 pixels without any completely visible pixel, with the
// official program. Of the first, 66 rows are 6% visible and the others 16%:
// typst compile --ppi 72 --input rows=66 limit.typ limit-66.png
// typst compile --ppi 72 --input rows=67 limit.typ limit-67.png
#set page(width: 100pt, height: 100pt, margin: 0pt, fill: rgb(0, 0, 0, 15))
#let rows = int(sys.inputs.at("rows", default: "66")) * 1pt
#place(dy: rows, rect(width: 100%, height: 100pt - rows, fill: rgb(0, 0, 0, 26)))
