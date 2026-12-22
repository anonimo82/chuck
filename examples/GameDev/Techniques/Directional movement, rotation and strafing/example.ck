// Top-down controls. World +x points right and +y points up.
@import "ChuGL";

class Pilot {
    0.0 => float x;
    0.0 => float y;
    pi / 2 => float heading;
    3.0 => float speed;
    pi => float turnRate;

    fun void step(int forward, int strafe, int turn, float dt) {
        turn * turnRate * dt => float angle;
        heading + angle / 2 => float mid;
        angle +=> heading;

        Math.sqrt(forward * forward + strafe * strafe) => float length;
        if (length == 0) return;
        speed * dt / length => float distance;
        // For constant input, the chord joins the endpoints of the arc.
        if (Math.fabs(angle) > 0.000001)
            Math.sin(angle / 2) / (angle / 2) *=> distance;

        Math.cos(mid) => float c;
        Math.sin(mid) => float s;
        distance * (forward * c + strafe * s) +=> x;
        distance * (forward * s - strafe * c) +=> y;
    }
}

fun void trace(int frames) {
    Pilot p;
    repeat (frames) p.step(1, 0, 0, 1.0 / frames);
    <<< "forward", p.x, p.y >>>;
    repeat (frames) p.step(0, 1, 0, 1.0 / frames);
    <<< "right", p.x, p.y >>>;
    repeat (frames) p.step(0, 0, -1, 0.5 / frames);
    <<< "clockwise (degrees)", p.heading * 180 / pi >>>;
    repeat (frames) p.step(-1, 0, 0, 1.0 / frames);
    <<< "reverse", p.x, p.y >>>;
    Pilot diagonal, curve;
    repeat (frames) diagonal.step(1, -1, 0, 1.0 / frames);
    <<< "diagonal", diagonal.x, diagonal.y >>>;
    repeat (frames) curve.step(1, 0, 1, 1.0 / frames);
    <<< "half circle", curve.x, curve.y >>>;
}

if (me.args() && me.arg(0) == "check") {
    trace(30);
    trace(120);
    me.exit();
}

GWindow.title("W/S move   A/D strafe   Arrows turn   R reset");
GG.camera().orthographic();
GG.camera().viewSize(12);

// Draw a one-unit grid behind the player.
GGen grid --> GG.scene();
fun void gridLine(vec2 a, vec2 b) {
    GLines line --> grid;
    line.positions([a, b]);
    line.width(0.018);
    line.color(@(0.14, 0.22, 0.31));
    line.posZ(-0.2);
}
for (-10 => int i; i <= 10; i++) {
    gridLine(@(i, -6), @(i, 6));
    if (Math.abs(i) <= 6) gridLine(@(-10, i), @(10, i));
}

// The first vertex is the nose. At zero rotation it points right.
GLines ship --> GG.scene();
ship.positions([@(0.65, 0.0), @(-0.35, 0.36), @(-0.35, -0.36), @(0.65, 0.0)]);
ship.width(0.075);
ship.color(@(0.2, 0.95, 0.82));
Pilot player;
while (true) {
    // Follow the player and recycle the grid in whole world units.
    GG.camera().posX(player.x);
    GG.camera().posY(player.y);
    grid.posX(Math.round(player.x));
    grid.posY(Math.round(player.y));
    ship.posX(player.x);
    ship.posY(player.y);
    ship.rotZ(player.heading);
    GG.nextFrame() => now;
    if (me.args() && me.arg(0) == "preview" && GG.fc() >= 10) {
        <<< "Rendered frames", GG.fc() >>>;
        GWindow.close();
        break;
    }
    GWindow.key(GWindow.KEY_W) - GWindow.key(GWindow.KEY_S) => int forward;
    GWindow.key(GWindow.KEY_D) - GWindow.key(GWindow.KEY_A) => int strafe;
    GWindow.key(GWindow.KEY_LEFT) - GWindow.key(GWindow.KEY_RIGHT) => int turn;
    player.step(forward, strafe, turn, GG.dt());
    if (GWindow.keyDown(GWindow.KEY_R)) new Pilot @=> player;
}
