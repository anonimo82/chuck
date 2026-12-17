// Blend two procedural textures using a mask and independent coordinates. The checkerboard is the base material.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
for (0 => int y; y<48; y++) for (0 => int x; x<64; x++) {
    0.22+0.3*((x/8+y/8)%2) => float base;
    0.5+0.5*Math.sin(0.5*x+0.16*y) => float band;
    x/63.0 => float mix;
    canvas.setPixel(x,y,(1-mix)*base*@(0.4,0.8,1)+mix*band*@(1,0.37,0.12));
}
canvas.present(me);
