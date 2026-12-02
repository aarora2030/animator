//// Stroke colors derived from each shape's roundness and orientation.

import gleam/float
import gleam/int
import gleam/string
import shape.{type Shape, Arc, Circle, Line}

@external(javascript, "./shape_geometry.mjs", "lineAngleDeg")
fn line_angle_deg(ax: Float, ay: Float, bx: Float, by: Float) -> Float

/// CSS hex color (#rrggbb) for a path from its shape and thickness.
pub fn stroke_color(shape: Shape, thickness: Float) -> String {
  let #(roundness, orientation) = metrics(shape)
  let hue = hue_degrees(shape, roundness, orientation)
  let sat =
    float.clamp(48.0 +. roundness *. 38.0 +. thickness *. 2.5, min: 40.0, max: 90.0)
  let light = float.clamp(50.0 +. thickness *. 0.8, min: 42.0, max: 68.0)
  hsl_to_hex(hue, sat, light)
}

/// Line: hue follows heading across the full wheel. Circle: fixed violet
/// (maximum roundness). Arc: roundness sets the base band; midpoint angle spreads hue.
fn hue_degrees(shape: Shape, roundness: Float, orientation: Float) -> Float {
  case shape {
    Line(..) -> float_mod(orientation, 360.0)
    Circle(..) -> 262.0
    Arc(..) ->
      float_mod(roundness *. 140.0 +. orientation *. 1.0, 360.0)
  }
}

fn metrics(shape: Shape) -> #(Float, Float) {
  case shape {
    Line(a, b) -> #(
      0.0,
      normalize_deg(line_angle_deg(a.x, a.y, b.x, b.y)),
    )
    Circle(..) -> #(1.0, 0.0)
    Arc(_, _, start, end) -> #(
      arc_roundness(start, end),
      normalize_deg({ start +. end } /. 2.0),
    )
  }
}

fn arc_roundness(start: Float, end: Float) -> Float {
  let sweep = float.absolute_value(end -. start)
  float.clamp(sweep /. 360.0, min: 0.0, max: 1.0)
}

fn normalize_deg(d: Float) -> Float {
  let n = float_mod(d, 360.0)
  case n <. 0.0 {
    True -> n +. 360.0
    False -> n
  }
}

fn float_mod(x: Float, by m: Float) -> Float {
  x -. float.floor(x /. m) *. m
}

fn hsl_to_hex(h: Float, s: Float, l: Float) -> String {
  let s1 = s /. 100.0
  let l1 = l /. 100.0
  let c = { 1.0 -. float.absolute_value(2.0 *. l1 -. 1.0) } *. s1
  let x =
    c *. { 1.0 -. float.absolute_value(float_mod(h /. 60.0, 2.0) -. 1.0) }
  let m = l1 -. c /. 2.0
  let #(r, g, b) = hue_sector(h, c, x, m)
  "#"
  <> byte_hex(r)
  <> byte_hex(g)
  <> byte_hex(b)
}

fn hue_sector(h: Float, c: Float, x: Float, m: Float) -> #(
  Float,
  Float,
  Float,
) {
  let sector = float.floor(h /. 60.0) |> float.round
  case sector {
    0 -> #(c +. m, x +. m, m)
    1 -> #(x +. m, c +. m, m)
    2 -> #(m, c +. m, x +. m)
    3 -> #(m, x +. m, c +. m)
    4 -> #(x +. m, m, c +. m)
    _ -> #(c +. m, m, x +. m)
  }
}

fn byte_hex(channel: Float) -> String {
  let n =
    float.round(float.clamp(channel *. 255.0, min: 0.0, max: 255.0))
    |> int.clamp(min: 0, max: 255)
  pad_hex(int.to_base16(n))
}

fn pad_hex(s: String) -> String {
  case string.length(s) {
    1 -> "0" <> s
    _ -> s
  }
}