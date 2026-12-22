// Top-down view. Positive x points right and positive y points down.
// The playable area extends left of the wall and above the bottom edge.
6.0 => float wallX;
8.0 => float bottomY;
1.0 => float radius;
2.0 => float x;
2.0 => float y;

fun void walk(float dx, float dy) {
    // Limit each component independently so the other one can still move.
    Math.min(x + dx, wallX - radius) => x;
    Math.min(y + dy, bottomY - radius) => y;
    <<< "center", x, y >>>;
}

// Hold down-right for six ticks, then step away from the corner.
for (0 => int tick; tick < 6; tick++) {
    walk(2.0, 1.0);
}
walk(-2.0, -1.0);
