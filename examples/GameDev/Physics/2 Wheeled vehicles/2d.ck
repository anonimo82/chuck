@(0,0) => vec2 position;
0.0 => float heading;
0.0 => float speed;
1.2 => float wheelbase;
0.12 => float steering;
for (int tick; tick < 50; tick++) {
    (2.4 - 0.5 * speed) * 0.02 +=> speed;
    speed * Math.tan(steering) / wheelbase * 0.02 +=> heading;
    @(Math.cos(heading),Math.sin(heading)) * (speed * 0.02) +=> position;
    if (tick % 10 == 0) <<< tick, position, heading, speed >>>;
    20::ms => now;
}
