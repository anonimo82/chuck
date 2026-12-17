// Differentiate the height map along both axes. Shade with the perturbed normal while keeping the silhouette fixed.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
fun float height(int x,int y) { return 2*Math.sin(x*0.36)*Math.cos(y*0.26); }
for (0 => int y; y<48; y++) for (0 => int x; x<64; x++) {
    (height(x+1,y)-height(x-1,y))/2 => float dx;
    (height(x,y+1)-height(x,y-1))/2 => float dy;
    Math.max(0,(-0.55*dx+0.82)/Math.sqrt(1+dx*dx+dy*dy)) => float light;
    canvas.setPixel(x,y,(0.2+0.8*light)*@(0.9,0.46,0.21));
}
canvas.present(me);
