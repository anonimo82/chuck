// Estimate transmittance from distance using an exponential function. Blend the object's color with the fog color.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
for (0 => int i; i<8; i++) {
    Math.exp(-0.12*(i+1)) => float t;
    canvas.fillRect(8*i,0,8,48,t*@(0.2,0.45,0.2)+(1-t)*@(0.75,0.8,0.87));
}
canvas.present(me);
