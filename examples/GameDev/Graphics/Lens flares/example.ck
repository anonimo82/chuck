// Place the lens flare elements along the line from the light to the center of the screen. Reduce their intensity when the light is occluded.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
12 => int lightX;
11 => int lightY;
0.7 => float visible;
for (0 => int i; i<5; i++) {
    0.5*i => float t;
    (lightX+(32-lightX)*t)$int => int x;
    (lightY+(24-lightY)*t)$int => int y;
    canvas.fillCircle(x,y,5-i,visible/(1+0.35*i)*@(1,0.56+0.09*i,0.45));
}
canvas.present(me);
