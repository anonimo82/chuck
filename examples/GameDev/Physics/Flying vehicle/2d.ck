@(0,0) => vec2 position;
@(4,0) => vec2 velocity;
for (int tick; tick < 50; tick++) {
    0.6 * velocity.x * velocity.x - 9.8 => float ay;
    (1.5 - velocity.x * 0.4) => float ax;
    @(ax,ay) * 0.02 +=> velocity;
    velocity * 0.02 +=> position;
    if (tick % 10 == 0) <<< tick, position, velocity >>>;
    20::ms => now;
}
