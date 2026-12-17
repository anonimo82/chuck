// Compute the sun's elevation from the time of day. Interpolate the sky color using that elevation and show the moon during the night.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
0.68 => float timeOfDay;
Math.sin(2*pi*(timeOfDay-0.25)) => float sun;
Math.max(0,sun) => float daylight;
for (0 => int y; y<48; y++) {
    y/47.0 => float horizon;
    canvas.fillRect(0,y,64,1,@(0.05,0.08,0.18)+daylight*@(0.25+0.35*horizon,0.48,0.7));
}
if (sun >= 0) canvas.fillCircle((timeOfDay*64)$int,(40-sun*34)$int,4,@(1,0.81,0.34));
else canvas.fillCircle((timeOfDay*64)$int,(40+sun*34)$int,4,@(0.74,0.81,0.96));
canvas.present(me);
