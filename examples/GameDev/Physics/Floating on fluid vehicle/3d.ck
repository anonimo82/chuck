@(0,0,0) => vec3 position;
@(0,0,0) => vec3 velocity;
for (int tick; tick < 50; tick++) {
    Math.max(0.0, Math.min(1.0, 0.5 - position.y)) * 18.0 - 9.8 => float ay;
    (1.5 - velocity.x * 0.4) => float ax;
    @(ax,ay,(0.7 - 0.4 * velocity.z)) * 0.02 +=> velocity;
    velocity * 0.02 +=> position;
    if (tick % 10 == 0) <<< tick, position, velocity >>>;
    20::ms => now;
}
