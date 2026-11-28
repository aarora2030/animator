// Trigonometry for tessellating curved shapes in Gleam (JS target only).

export function polarPoint(cx, cy, radius, degrees) {
  const rad = (degrees * Math.PI) / 180;
  return [cx + radius * Math.cos(rad), cy + radius * Math.sin(rad)];
}

export function lineAngleDeg(ax, ay, bx, by) {
  return (Math.atan2(by - ay, bx - ax) * 180) / Math.PI;
}