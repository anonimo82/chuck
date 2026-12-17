// Project a mask into the surface's local rectangle and blend the decal using its opacity.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
canvas.fillRect(0,0,64,48,@(0.56,0.62,0.66));
for (0 => int y; y<48; y++) for (0 => int x; x<64; x++) {
    (x-28)/15.0 => float u;
    (y-24)/8.0 => float v;
    Math.max(0,1-u*u-v*v) => float alpha;
    canvas.setPixel(x,y,(1-alpha)*canvas.getPixel(x,y)+alpha*@(0.27,0.18,0.4));
}
canvas.present(me);
