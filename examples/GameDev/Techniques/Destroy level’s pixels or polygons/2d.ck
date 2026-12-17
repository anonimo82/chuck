// Carve a disk out of the solid-pixel map and redraw the terrain. Use the same map for collision detection.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
int solid[3072];
for (0 => int y; y<canvas.h; y++) for (0 => int x; x<canvas.w; x++) {
    (x-32)*(x-32)+(y-26)*(y-26) => int distance;
    y>=22 && distance>100 => solid[y*canvas.w+x];
    if (solid[y*canvas.w+x]) canvas.setPixel(x,y,@(0.35,0.64,0.24));
}
canvas.present(me);
