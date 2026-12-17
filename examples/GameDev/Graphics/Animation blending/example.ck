// Interpolate each bone's local pose, then build the chain. Here the angles already share a continuous range.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
[0.0,0.8] @=> float poseA[];
[1.6,-0.5] @=> float poseB[];
for (0 => int i; i<5; i++) {
    i/4.0 => float weight;
    poseA[0]*(1-weight)+poseB[0]*weight => float a;
    a+poseA[1]*(1-weight)+poseB[1]*weight => float b;
    4+13*i => int x;
    x+8*Math.cos(a) => float cx;
    16+8*Math.sin(a) => float cy;
    canvas.drawLine(x,16,cx$int,cy$int,@(0.45,0.9,0.8));
    canvas.drawLine(cx$int,cy$int,(cx+8*Math.cos(b))$int,(cy+8*Math.sin(b))$int,@(0.7,0.6,1));
}
canvas.present(me);
