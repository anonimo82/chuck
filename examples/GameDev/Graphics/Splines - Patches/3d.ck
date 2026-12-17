// Evaluate the cubic Bezier basis along U and V. The product of the basis functions weights the sixteen patch control points.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
fun float base(int i,float t) {
    if (i==0) return (1-t)*(1-t)*(1-t);
    if (i==1) return 3*t*(1-t)*(1-t);
    if (i==2) return 3*t*t*(1-t);
    return t*t*t;
}
for (0 => int v; v<=32; v++)
    for (0 => int u; u<=40; u++) {
        0.0 => float z;
        for (1 => int j; j<=2; j++)
            for (1 => int i; i<=2; i++) 18*base(i,u/40.0)*base(j,v/32.0) +=> z;
        if (!(u%5) || !(v%4)) canvas.setPixel(u+10,(v+8-z)$int,@(0.5,0.8,0.95));
    }
canvas.present(me);
