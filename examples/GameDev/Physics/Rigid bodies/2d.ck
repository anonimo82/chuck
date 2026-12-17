@(0,2) => vec2 position;
@(1,-2) => vec2 velocity;
0.0 => float angle;
1.2 => float spin;
0.4 => float radius;
for (int tick; tick < 50; tick++) {
    9.8 * 0.02 -=> velocity.y;
    velocity * 0.02 +=> position;
    if (position.y < radius && velocity.y < 0) {
        radius => position.y;
        -0.6 * velocity.y => velocity.y;
        0.85 *=> spin;
    }
    spin * 0.02 +=> angle;
    if (tick % 10 == 0) <<< tick, position, angle >>>;
    20::ms => now;
}
