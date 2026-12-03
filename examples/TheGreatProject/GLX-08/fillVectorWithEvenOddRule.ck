// GLX-08.05: fill paths using the even-odd rule.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addPath("M 2 2 L 30 2 L 30 30 L 2 30 Z M 8 8 L 24 8 L 24 24 L 8 24 Z",
                    0xc05030,1.0),"create nested contours with the same winding");
int pixels[4096];
check(image.setAdvancedPaint(0,1,0,0,4),"select the even-odd rule");
check(image.exportPixels(32,32,pixels),"render RGBA pixels");
check(pixels[(16*32+16)*4+3]==0,"leave the doubly covered center transparent");
<<< "alpha at the center",pixels[(16*32+16)*4+3] >>>;
