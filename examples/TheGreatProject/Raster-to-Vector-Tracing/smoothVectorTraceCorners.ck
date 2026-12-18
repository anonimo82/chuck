// GLX-22.14: round the corners of a traced contour.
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
check(image.traceContours(5,5,source,palette,1,1,0,0,1,0xff0000,1,0.0),"trace unsmoothed corners");
image.getPath(0)=>string sharp;
check(image.traceContours(5,5,source,palette,1,1,0,0,1,0xff0000,1,0.25),"round the contour corners");
check(image.getPath(0)!=sharp,"confirm the path geometry changed");
<<< "rounded contour",image.getPath(0) >>>;
