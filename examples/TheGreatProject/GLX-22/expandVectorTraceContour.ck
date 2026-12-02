// GLX-22.10: expand a contour by one pixel.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
int source[100],traced[100],palette[0];
255=>source[51];
check(image.traceContours(5,5,source,palette,1,1,0,0,1,0xff0000,1,0.0) &&
      image.exportPixels(5,5,traced),"expand and render an isolated opaque pixel");
check(traced[47]==255 && traced[31]==255 && traced[27]==0,"grow to axial neighbors without filling the diagonal");
<<< "neighbor and diagonal alpha",traced[47],traced[27] >>>;
