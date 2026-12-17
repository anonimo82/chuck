// d/a run along the course; j jumps forward; . waits.
"ddjddddddddddddddddd" => string controls;
if (me.args()) me.arg(0) => controls;

fun int groundAt(float x) { return x < 3.0 || x >= 6.0; }
2.0 => float tokenX;
0.0 => float x => float y => float vy => float checkpoint;
1 => int grounded => int enemyAlive;
0 => int tokens => int falls => int finished;
for (int tick; tick < controls.length() && !finished; tick++) {
    controls.charAt(tick) => int action;
    x => float oldX;
    y => float oldY;
    if (action == 100 || action == 106) 1.0 +=> x;
    if (action == 97) Math.max(0.0,x-1.0) => x;
    if (action == 106 && grounded) 2.4 => vy;

    0.6 -=> vy;
    vy +=> y;
    0 => grounded;
    if (enemyAlive && oldY >= 0.6 && y < 0.6) {
        oldX + (x-oldX)*((oldY-0.6)/(oldY-y)) => float contactX;
        if (Math.fabs(contactX-8.0) <= 0.8) {
            0 => enemyAlive;
            0.6 => y;
            1.5 => vy;
            <<< "Stomped the patrol" >>>;
        }
    }
    if (oldY >= 0.0 && y <= 0.0 && vy < 0
        && groundAt(oldX+(x-oldX)*oldY/(oldY-y)) && groundAt(x)) {
        0.0 => y => vy;
        1 => grounded;
        if (x >= 6.0 && checkpoint == 0.0) {
            6.0 => checkpoint;
            <<< "Checkpoint activated" >>>;
        }
    }
    if (tokens == 0 && Math.fabs(x-tokenX) < 0.5 && Math.fabs(y) < 0.5) {
        tokens++;
        <<< "Token collected" >>>;
    }

    if (y < -3.0 || (enemyAlive && y < 0.6 && Math.fabs(x-8.0) <= 0.6)) {
        falls++;
        checkpoint => x;
        0.0 => y => vy;
        1 => grounded;
        <<< "Respawn at", x >>>;
    }
    if (x >= 17.0 && grounded && tokens > 0) 1 => finished;
    <<< "Tick", tick, "position", x,y, "grounded", grounded >>>;
    80::ms => now;
}
<<< "Course complete", finished, "tokens", tokens, "falls", falls >>>;
