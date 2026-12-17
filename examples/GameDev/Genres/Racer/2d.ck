// Top-view racer follows a generated polygonal circuit.
[@(0.,0.),@(5.,0.),@(5.,4.),@(0.,4.),@(0.,0.)] @=> vec2 gates[];
gates[0] => vec2 position;
@(0.,0.) => vec2 velocity;
1 => int gate;
for (int tick; tick < 300 && gate < gates.size(); tick++) {
    gates[gate]-position => vec2 offset;
    offset.magnitude() => float distance;
    if (distance < 0.3) {
        <<< "Gate", gate, "map position", position >>>;
        gate++;
        continue;
    }
    offset * (Math.min(3.0,distance*6.0)/distance) => vec2 targetVelocity;
    (targetVelocity-velocity)*0.3 +=> velocity;
    velocity*0.05 +=> position;
    50::ms => now;
}
<<< "Lap complete:", gate == gates.size() >>>;
