// Integrate several positions over the exposure interval. Averaging the samples spreads the color along the motion path.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
for (0 => int y; y<48; y++) for (0 => int x; x<64; x++) {
    0 => int covered;
    for (0 => int i; i<8; i++) {
        x-12-5*i => int dx;
        y-24 => int dy;
        if (dx*dx+dy*dy < 36) covered++;
    }
    canvas.setPixel(x,y,0.09*@(1,1,1)+covered/8.0*@(0.22,0.7,0.85));
}
canvas.present(me);
