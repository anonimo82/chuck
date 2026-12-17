// Combine waves at different frequencies to build a height map. Project rows at increasing distances and shade the ridges by elevation.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
for (0 => int z; z<12; z++)
    for (0 => int x; x<64; x++) {
        2.0*Math.sin(x*0.22+z*0.7)+3*Math.cos(x*0.12-z*0.55) => float h;
        canvas.setPixel(x,(10+2.7*z-h)$int,@(0.25+0.015*z,0.52+0.04*h,0.24));
    }
canvas.present(me);
