// Reflect the scene across the mirror plane. Copy only the pixels that fall inside the reflective area.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
canvas.fillRect(0,24,64,24,@(0.12,0.24,0.31));
canvas.fillCircle(25,11,6,@(0.9,0.45,0.27));
canvas.fillRect(37,8,6,14,@(0.45,1,0.8));
for (24 => int y; y<48; y++) for (12 => int x; x<52; x++)
    canvas.setPixel(x,y,@(0.12,0.24,0.31)+0.66*canvas.getPixel(x,47-y));
canvas.present(me);
