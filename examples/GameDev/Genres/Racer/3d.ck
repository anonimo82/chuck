// Checkpoints are gates spanning X at successive Z distances.
[12.,24.,40.] @=> float gateDepth[];
[-1.,2.,0.] @=> float gateCenter[];
@(0.,0.8,0.) => vec3 car;
0 => int nextGate;
for (int tick; tick < 50 && nextGate < gateDepth.size(); tick++) {
    car.z => float previousDepth;
    if (car.x < gateCenter[nextGate]) 0.25 +=> car.x;
    if (car.x > gateCenter[nextGate]) 0.25 -=> car.x;
    1.0 +=> car.z;
    if (previousDepth < gateDepth[nextGate] && car.z >= gateDepth[nextGate]) {
        if (Math.fabs(car.x - gateCenter[nextGate]) <= 1.5) {
            <<< "Checkpoint", nextGate + 1, "tick", tick >>>;
            nextGate++;
        } else <<< "Missed checkpoint" >>>;
    }
    if (nextGate < gateDepth.size() && tick % 5 == 0) {
        gateDepth[nextGate] - car.z => float depth;
        if (depth > 0) <<< "View-space gate x:", (gateCenter[nextGate]-car.x)/depth, "scale:", 1.0/depth >>>;
    }
    20::ms => now;
}
<<< "Finished:", nextGate == gateDepth.size() >>>;
