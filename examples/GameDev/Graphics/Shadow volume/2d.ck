// Extrude the silhouette edges away from the light. This 2D cross section tests whether a point lies inside the volume, illustrating the geometry behind a 3D stencil implementation.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
fun float side(float ax,float ay,float bx,float by,float x,float y) {
    return (bx-ax)*(y-ay)-(by-ay)*(x-ax);
}
for (0 => int y; y<48; y++) for (0 => int x; x<64; x++) {
    x>=24 && side(24,18,60,-2,x,y)>=0 && side(24,28,60,48,x,y)<=0 => int shadow;
    if (shadow) canvas.setPixel(x,y,@(0.14,0.17,0.26));
    else canvas.setPixel(x,y,@(0.7,0.67,0.5));
}
canvas.fillRect(23,18,2,11,@(0.1,0.1,0.1));
canvas.fillCircle(12,23,2,@(1,1,0.8));
canvas.present(me);
