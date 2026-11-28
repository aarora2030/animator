//// Tessellate curved shapes into polylines for the canvas renderer.

import gleam/float
import gleam/int
import gleam/list
import shape.{type Point, type Shape, Arc, Circle, Line, Point}

@external(javascript, "./shape_geometry.mjs", "polarPoint")
fn polar_point(cx: Float, cy: Float, radius: Float, degrees: Float) -> #(
  Float,
  Float,
)

const full_circle_segments = 72

pub fn shape_points(shape: Shape) -> List(Point) {
  case shape {
    Line(a, b) -> [a, b]
    Circle(center, radius) ->
      arc_like_points(center, radius, 0.0, 360.0, full_circle_segments)
    Arc(center, radius, start, end) -> {
      let sweep = float.absolute_value(end -. start)
      let segments =
        float.max(8.0, sweep /. 5.0)
        |> float.round
        |> int.clamp(min: 8, max: 180)
      arc_like_points(center, radius, start, end, segments)
    }
  }
}

fn arc_like_points(
  center: Point,
  radius: Float,
  start: Float,
  end: Float,
  segments: Int,
) -> List(Point) {
  list.map(
    int.range(from: 0, to: segments + 1, with: [], run: fn(acc, i) {
      list.append(acc, [i])
    }),
    fn(i) {
    let t = int.to_float(i) /. int.to_float(segments)
    let deg = start +. { end -. start } *. t
    let #(x, y) = polar_point(center.x, center.y, radius, deg)
    Point(x, y)
    },
  )
}