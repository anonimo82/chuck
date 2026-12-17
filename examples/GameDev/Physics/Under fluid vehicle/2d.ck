@(0,-1) => vec2 position;
@(0,0) => vec2 velocity;
for (int tick; tick < 50; tick++) {
    9.2 - 9.8 - 1.8 * velocity.y + (tick < 24 ? 1.2 : -1.2) => float ay;
    (1.5 - velocity.x * 0.4) => float ax;
    @(ax,ay) * 0.02 +=> velocity;
    velocity * 0.02 +=> position;
    if (tick % 10 == 0) <<< tick, position, velocity >>>;
    20::ms => now;
}
