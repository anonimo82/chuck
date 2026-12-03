// GLX-09.04: disable and restore a stroke.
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
check(image.setShapeStroke(0,-1,0.0,2),"update the line paint");
check(image.exportPixels(32,32,pixels),"render RGBA pixels");
check(pixels[(16*32+16)*4+3]==0,"remove the visible stroke");
check(image.setShapeStroke(0,0xc05030,1.0,2),"update the line paint");
check(image.exportPixels(32,32,pixels),"render RGBA pixels");
check(pixels[(16*32+16)*4+3]==255,"verify the restored stroke");
<<< "alpha at the center",pixels[(16*32+16)*4+3] >>>;
