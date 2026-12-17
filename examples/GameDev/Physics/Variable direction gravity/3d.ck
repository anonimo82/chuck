@(0,0,0) => vec3 position;
@(0,0,0) => vec3 velocity;
for (int tick; tick < 50; tick++) {
    tick < 25 ? -9.8 : 0.0 => float ay;
    (tick < 25 ? 0.0 : -9.8) => float ax;
    @(ax,ay,(tick < 25 ? 0.0 : 4.0)) * 0.02 +=> velocity;
    velocity * 0.02 +=> position;
    if (tick % 10 == 0) <<< tick, position, velocity >>>;
    20::ms => now;
}
