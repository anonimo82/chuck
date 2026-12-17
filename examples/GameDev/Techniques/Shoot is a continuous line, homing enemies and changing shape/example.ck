// Beam, homing, and shape changes are distinct projectile modes.
[@(6.,0.),@(5.,2.)] @=> vec2 enemy[];
[0.45,0.65] @=> float enemyRadius[];
@(0.,0.) => vec2 origin;
for (int tick; tick < 8; tick++) {
    9.0 => float beamEnd;
    for (int i; i < enemy.size(); i++) {
        enemy[i] - origin => vec2 offset;
        if (offset.x < 0 || Math.fabs(offset.y) > enemyRadius[i]) continue;
        offset.x - Math.sqrt(enemyRadius[i]*enemyRadius[i] - offset.y*offset.y) => float entry;
        Math.min(beamEnd,Math.max(0.0,entry)) => beamEnd;
    }
    enemy[1] - origin => vec2 toward;
    if (toward.magnitude() > 0.001) toward * (0.25 / toward.magnitude()) +=> origin;
    0.12 + tick * 0.04 => float size;
    <<< tick, "beam length", beamEnd, "homing position", origin, "shape", tick < 4 ? "circle" : "diamond", "radius", size >>>;
    33::ms => now;
}
