// Freeze the camera when the death sequence starts. Integrate the initial impulse and gravity until the character leaves the screen.

4.0 => float y;
3.0 => float vy;
8.0 => float camera;
while (y > -1) {
    0.98 -=> vy;
    vy * 0.1 +=> y;
    <<< "fixed camera and fall", camera, y >>>;
    100::ms => now;
}
