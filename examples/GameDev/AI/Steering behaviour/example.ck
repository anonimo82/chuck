@(0.0, 0.0) => vec2 position;
@(0.0, 0.0) => vec2 velocity;
@(4.0, 2.0) => vec2 target;
for (int tick; tick < 40; tick++) {
    target - position => vec2 offset;
    offset.magnitude() => float distance;
    @(0.0, 0.0) => vec2 desired;
    if (distance > 0.001) offset * (Math.min(3.0, distance * 2.0) / distance) => desired;
    (desired - velocity) * 0.3 +=> velocity;
    velocity * 0.1 +=> position;
    if (tick % 5 == 0) <<< tick, position, distance >>>;
    100::ms => now;
}
