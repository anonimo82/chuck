fun vec3 cross(vec3 a,vec3 b) {
    return @(a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x);
}
@(0.,1.,1.) => vec3 axis;
axis / axis.magnitude() => axis;
@(1.4,0.,0.) => vec3 rest;
rest => vec3 tip;
@(0.,0.,0.) => vec3 velocity;
0.0 => float angle;
0.0 => float spin;
0 => int detached;
for (int tick; tick < 60; tick++) {
    (tick < 30 ? 6.0 : 20.0) => float torque;
    if (!detached && torque > 12.0) {
        1 => detached;
        cross(axis,tip)*spin => velocity;
    }
    if (detached) {
        9.8*0.02 -=> velocity.y;
        velocity*0.02 +=> tip;
    } else {
        (torque-spin)*0.02 +=> spin;
        spin*0.02 +=> angle;
        if (angle > 0.7) { 0.7 => angle; 0.0 => spin; }
        rest*Math.cos(angle)+cross(axis,rest)*Math.sin(angle) => tip;
    }
    if (tick % 10 == 0) <<< tick, tip, detached >>>;
    20::ms => now;
}
