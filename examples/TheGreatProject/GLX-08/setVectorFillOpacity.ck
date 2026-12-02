// GLX-08.02: set fill alpha.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addRect(4,4,24,24,0xc05030,1.0),"create a rectangle");
int pixels[4096];
check(image.setShapeFill(0,0xc05030,0.5),"set half-opacity paint");
check(image.exportPixels(32,32,pixels),"render RGBA pixels");
check(pixels[(16*32+16)*4+3]>=127 && pixels[(16*32+16)*4+3]<=128,"measure half opacity");
<<< "fill alpha byte",pixels[(16*32+16)*4+3] >>>;
