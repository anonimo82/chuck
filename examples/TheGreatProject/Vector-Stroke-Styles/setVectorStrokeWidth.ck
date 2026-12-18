// GLX-09.03: widen a stroke.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addLine(6,16,24,16,2,0xc05030,1.0),"create a horizontal line");
int pixels[4096];
check(image.setShapeStroke(0,0xc05030,1.0,8),"update the line paint");
check(image.exportPixels(32,32,pixels),"render RGBA pixels");
check(pixels[(18*32+16)*4+3]==255,"paint pixels beyond the original two-unit stroke");
<<< "alpha two pixels away from the centerline",pixels[(18*32+16)*4+3] >>>;
