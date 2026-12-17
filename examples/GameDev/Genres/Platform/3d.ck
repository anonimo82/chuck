@(0.,0.,0.) => vec3 position;
@(1.6,4.2,0.9) => vec3 velocity;
for (int tick; tick < 100; tick++) {
    position.y => float oldY;
    9.8*0.02 -=> velocity.y;
    velocity*0.02 +=> position;
    if (velocity.y < 0 && oldY >= 0 && position.y <= 0
        && position.x >= 1.1 && position.x <= 2.3 && position.z >= 0.4 && position.z <= 1.2) {
        0.0 => position.y;
        <<< "Landed on box", position >>>;
        break;
    }
    if (position.y < -2.0) { <<< "Missed box", position >>>; break; }
    20::ms => now;
}
