// Emit fragments radially and slow them with drag. Draw a bright front and trails that fade with age.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
for (0 => int i; i<24; i++) {
    i*2*pi/24 => float a;
    2+i%4 => float v;
    32.0 => float x;
    24.0 => float y;
    for (0 => int k; k<5; k++) {
        v*Math.cos(a) +=> x;
        v*Math.sin(a)+0.16*k +=> y;
        0.83 *=> v;
        canvas.setPixel(x$int,y$int,@(1,0.8-0.12*k,0.18));
    }
}
canvas.fillCircle(32,24,4,@(1,0.9,0.56));
canvas.present(me);
