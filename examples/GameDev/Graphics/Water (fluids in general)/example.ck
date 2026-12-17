// Add waves with different phases to animate the water surface. Use the height derivative to shade the crests.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
1.5 => float timeValue;
for (0 => int x; x<64; x++) {
    2*Math.sin(0.3*x-timeValue)+Math.sin(0.53*x+2*timeValue) => float wave;
    (20+wave)$int => int y;
    0.6*Math.cos(0.3*x-timeValue)+0.53*Math.cos(0.53*x+2*timeValue) => float slope;
    canvas.fillRect(x,y,1,48-y,@(0.12,0.54+0.12*slope,0.7));
    canvas.setPixel(x,y,@(0.4,0.82,0.9));
}
canvas.present(me);
