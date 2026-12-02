//// The drawings that a browser with no saved library starts with: each one's
//// name and source.

pub const all = [
  #(
    "fan",
    "fn draw(shape_slider: Int) -> List(Path) {
  fan(30, Point(-200, -200))
}

fn fan(n: Int, start: Point) -> List(Path) {
  case n > 0 {
    True -> [Path(Line(start, Point(n * 10, 200)), 0, 30, 3), ..fan(n - 1, start)]
    False -> []
  }
}
",
  ),
  #(
    "square_spiral",
    "fn draw(shape_slider: Int) -> List(Path) {
  let turns = 20 + shape_slider / 4
  spiral(Point(0, 0), Point(1, 0), 0, turns)
}

fn spiral(p: Point, d: Point, i: Int, n: Int) -> List(Path) {
  case i == n {
    True -> []
    False -> {
      let len = { i / 2 + 1 } * 24
      let q = Point(p.x + d.x * len, p.y + d.y * len)
      [
        Path(Line(p, q), i * 3, i * 3 + 3, 3),
        ..spiral(q, Point(0 - d.y, d.x), i + 1, n)
      ]
    }
  }
}
",
  ),
  #(
    "string_art",
    "fn draw(shape_slider: Int) -> List(Path) {
  let n = 8 + shape_slider / 10
  list.flatten([
    quadrant(1, 1, n, 0),
    quadrant(-1, 1, n, n + 1),
    quadrant(-1, -1, n, { n + 1 } * 2),
    quadrant(1, -1, n, { n + 1 } * 3),
  ])
}

fn quadrant(sx: Int, sy: Int, n: Int, base: Int) -> List(Path) {
  strings(0, sx, sy, n, base)
}

fn strings(i: Int, sx: Int, sy: Int, n: Int, base: Int) -> List(Path) {
  case i > n {
    True -> []
    False -> {
      let a = Point(sx * 420 * i / n, 0)
      let b = Point(0, sy * 420 * { n - i } / n)
      let t = { base + i } * 2
      [Path(Line(a, b), t, t + 8, 2), ..strings(i + 1, sx, sy, n, base)]
    }
  }
}
",
  ),
  #(
    "round_spectrum",
    "fn draw(shape_slider: Int) -> List(Path) {
  let spokes = 6 + shape_slider / 15
  list.flatten([
    hub(spokes),
    spokes_out(spokes, 0),
  ])
}

fn hub(n: Int) -> List(Path) {
  [
    Path(Circle(Point(0, 0), 40 + n * 3), 0, 20, 4),
    Path(Arc(Point(0, 0), 120, 0, 90), 5, 25, 3),
    Path(Arc(Point(0, 0), 120, 90, 180), 10, 30, 3),
    Path(Arc(Point(0, 0), 120, 180, 270), 15, 35, 3),
    Path(Arc(Point(0, 0), 120, 270, 360), 20, 40, 3),
  ]
}

fn spokes_out(n: Int, i: Int) -> List(Path) {
  case i >= n {
    True -> []
    False -> {
      let a = i * 360 / n
      let rad = 200 + i * 8
      let x = rad * a / 90
      let y = rad * { 90 - a } / 90
      [
        Path(Line(Point(0, 0), Point(x, y)), 8 + i * 2, 18 + i * 2, 2),
        ..spokes_out(n, i + 1)
      ]
    }
  }
}
",
  ),
  #(
    "line_fan",
    "fn draw(shape_slider: Int) -> List(Path) {
  let n = 10 + shape_slider / 10
  let rad = 180 + shape_slider / 2
  line_fan(0, n, rad)
}

fn line_fan(i: Int, n: Int, rad: Int) -> List(Path) {
  case i >= n {
    True -> []
    False -> {
      let a = i * 360 / n
      let x = rad * a / 90
      let y = rad * { 90 - a } / 90
      [
        Path(Line(Point(0, 0), Point(x, y)), i, i + 8, 2 + i % 5),
        ..line_fan(i + 1, n, rad)
      ]
    }
  }
}
",
  ),
  #(
    "tree",
    "fn draw(shape_slider: Int) -> List(Path) {
  let depth = 4 + shape_slider / 20
  branch(Point(0, 420), Point(0, -220), 0, depth)
}

fn branch(p: Point, d: Point, level: Int, depth: Int) -> List(Path) {
  case level == depth {
    True -> []
    False -> {
      let q = Point(p.x + d.x, p.y + d.y)
      let left = Point({ d.x - d.y } / 2, { d.y + d.x } / 2)
      let right = Point({ d.x + d.y } / 2, { d.y - d.x } / 2)
      [
        Path(Line(p, q), level * 4, level * 4 + 4, depth - level),
        ..list.append(
          branch(q, left, level + 1, depth),
          branch(q, right, level + 1, depth),
        )
      ]
    }
  }
}
",
  ),
]
