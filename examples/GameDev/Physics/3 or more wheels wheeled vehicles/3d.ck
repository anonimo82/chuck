@(0,0,0) => vec3 position;
0.0 => float heading;
0.0 => float speed;
2.6 => float wheelbase;
0.22 => float steering;
for (int tick; tick < 50; tick++) {
    (2.4 - 0.5 * speed) * 0.02 +=> speed;
    speed * Math.tan(steering) / wheelbase * 0.02 +=> heading;
    @(Math.sin(heading),0,Math.cos(heading)) * (speed * 0.02) +=> position;
    0.0 => float suspensionPitch;
    if (position.z > 0.3) 0.08 => suspensionPitch;
    suspensionPitch * wheelbase => position.y;
    if (tick % 10 == 0) <<< tick, position, heading, speed >>>;
    20::ms => now;
}
