@(0,-1,0) => vec3 position;
@(0,0,0) => vec3 velocity;
for (int tick; tick < 50; tick++) {
    9.2 - 9.8 - 1.8 * velocity.y + (tick < 24 ? 1.2 : -1.2) => float ay;
    (1.5 - velocity.x * 0.4) => float ax;
    @(ax,ay,(0.7 - 0.4 * velocity.z)) * 0.02 +=> velocity;
    velocity * 0.02 +=> position;
    if (tick % 10 == 0) <<< tick, position, velocity >>>;
    20::ms => now;
}
