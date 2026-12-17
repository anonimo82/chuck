[@(0,1,0),@(0,1,0),@(0,1,0)] @=> vec3 points[];
[@(-2,3,1),@(0,4,-1),@(2,3,2)] @=> vec3 velocity[];
for (int tick; tick < 50; tick++) {
    for (int i; i < points.size(); i++) {
        9.8 * 0.02 -=> velocity[i].y;
        velocity[i] * 0.02 +=> points[i];
        if (points[i].y < 0) {
            -points[i].y => points[i].y;
            -0.55 * velocity[i].y => velocity[i].y;
        }
    }
    if (tick % 10 == 0) <<< tick, points[0], points[1], points[2] >>>;
    20::ms => now;
}
