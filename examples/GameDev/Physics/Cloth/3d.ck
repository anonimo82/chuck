[@(0,1,0), @(0.7,1,0.25), @(0,0.30000000000000004,0), @(0.7,0.30000000000000004,0.25)] @=> vec3 points[];
vec3 velocity[4];
vec3 force[4];
[0,0,1,2,0,1] @=> int from[];
[1,2,3,3,3,2] @=> int to[];
float rest[from.size()];
int broken[from.size()];
for (int i; i < from.size(); i++) (points[to[i]] - points[from[i]]).magnitude() => rest[i];
@(2,0,1) => velocity[3];
for (int tick; tick < 50; tick++) {
    for (int i; i < points.size(); i++) @(0,-9.8,0) - velocity[i]*1.3 => force[i];
    for (int i; i < from.size(); i++) {
        if (broken[i]) continue;
        from[i] => int a;
        to[i] => int b;
        points[b] - points[a] => vec3 delta;
        delta.magnitude() => float length;
        if (length < 0.00001) continue;

        delta * (45.0 * (length - rest[i]) / length) => vec3 spring;
        spring +=> force[a];
        spring -=> force[b];
    }
    for (1 => int i; i < points.size(); i++) {
        force[i] * 0.02 +=> velocity[i];
        velocity[i] * 0.02 +=> points[i];
    }
    if (tick % 10 == 0) <<< tick, points[3], broken[0] >>>;
    20::ms => now;
}
