// Update particle position, velocity, and lifetime at the simulation step. Draw only the particles that are still active.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
for (0 => int i; i<36; i++) {
    2*pi*i/36 => float a;
    4+i%6 => int health;
    (i%10)+1 => int step;
    if (step<health) {
        (32+2*step*Math.cos(a))$int => int x;
        (24+2*step*Math.sin(a)+0.08*step*step)$int => int y;
        (1-step/(health$float))*@(0.8,0.9,1) => vec3 c;
        canvas.fillCircle(x,y,1,c);
    }
}
canvas.present(me);
