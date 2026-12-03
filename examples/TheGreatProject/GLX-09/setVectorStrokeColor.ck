// GLX-09.01: change the stroke color.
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
check(image.setShapeStroke(0,0x3366cc,1.0,2),"update the line paint");
check(image.exportPixels(32,32,pixels),"render RGBA pixels");
check(pixels[(16*32+16)*4+2]==204,"sample the blue stroke");
<<< "stroke RGB",pixels[(16*32+16)*4],pixels[(16*32+16)*4+1],pixels[(16*32+16)*4+2] >>>;
