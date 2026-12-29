#set page(paper: "a4", margin: 2.5cm)
#set text(size: 11pt, lang: "en")

= A small sample paper

Type on the left, and the page on the right follows. Text can be *bold* or
_italic_. An empty line starts a new paragraph.

== A list

- The first thing
- The second thing
  - Something that belongs to it

== A formula

The area of a circle with radius $r$ is

$ A = pi r^2 $

== A table

#table(
  columns: 3,
  [*Day*], [*Boats*], [*Weather*],
  [Monday], [12], [Sun],
  [Tuesday], [7], [Rain],
)

== A drawing

#figure(
  image("drawing.svg", width: 60%),
  caption: [A boat at sea],
)
