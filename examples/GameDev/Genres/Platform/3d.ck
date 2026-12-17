// d/a move on X, w/s move on Z, j jumps forward, and . waits.
"ddjwdddddddddddddd" => string controls;
if (me.args()) me.arg(0) => controls;

fun int support(vec3 point) {
    return point.x < 3.0 && Math.fabs(point.z) <= 1.0
        || point.x >= 6.0 && point.x <= 18.0 && point.z >= 0.5 && point.z <= 2.0;
}

@(0.,0.,0.) => vec3 position => vec3 checkpoint;
@(2.,0.,0.) => vec3 token;
0.0 => float vy;
1 => int grounded => int patrol;
0 => int tokens => int falls => int finished;
for (int tick; tick < controls.length() && !finished; tick++) {
    controls.charAt(tick) => int action;
    position => vec3 previous;
    if (action == 100 || action == 106 || action == 119) 1.0 +=> position.x;
    if (action == 97) Math.max(0.0,position.x-1.0) => position.x;
    if (action == 119) 1.0 +=> position.z;
    if (action == 115) 1.0 -=> position.z;
    if (action == 106 && grounded) 2.4 => vy;
    0.6 -=> vy;
    vy +=> position.y;
    0 => grounded;
    if (patrol && previous.y >= 0.6 && position.y < 0.6) {
        previous + (position-previous)*((previous.y-0.6)/(previous.y-position.y)) => vec3 contact;
        if (Math.fabs(contact.x-8.0) <= 0.8 && Math.fabs(contact.z-1.0) <= 0.45) {
            0 => patrol;
            0.6 => position.y;
            1.5 => vy;
            <<< "Stomped the patrol" >>>;
        }
    }
    if (previous.y >= 0.0 && position.y <= 0.0 && vy < 0) {
        previous + (position-previous)*(previous.y/(previous.y-position.y)) => vec3 contact;
        if (support(contact) && support(position)) {
            0.0 => position.y => vy;
            1 => grounded;
            if (position.x >= 6.0 && checkpoint.x == 0.0) {
                @(6.5,0.,1.0) => checkpoint;
                <<< "Checkpoint activated" >>>;
            }
        }
    }
    if (!tokens && (position-token).magnitude() < 0.5) {
        tokens++;
        <<< "Token collected" >>>;
    }
    if (position.y < -3.0 || (patrol && position.y < 0.6 && Math.fabs(position.x-8.0) <= 0.6
        && Math.fabs(position.z-1.0) <= 0.45)) {
        falls++;
        checkpoint => position;
        0.0 => vy;
        1 => grounded;
        <<< "Respawn at", position >>>;
    }
    if (position.x >= 17.0 && grounded && tokens > 0) 1 => finished;
    <<< "Tick", tick, "world position", position, "grounded", grounded >>>;
    80::ms => now;
}
<<< "Course complete", finished, "tokens", tokens, "falls", falls >>>;
