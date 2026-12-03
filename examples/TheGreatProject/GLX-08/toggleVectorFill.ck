// GLX-08.03: disable and restore a fill.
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
check(image.setShapeFill(0,-1,0.0),"disable fill paint");
check(image.exportPixels(32,32,pixels),"render RGBA pixels");
check(pixels[(16*32+16)*4+3]==0,"verify the disabled fill");
check(image.setShapeFill(0,0xc05030,1.0),"restore the fill");
check(image.exportPixels(32,32,pixels),"render RGBA pixels");
check(pixels[(16*32+16)*4+3]==255,"verify the restored fill");
<<< "alpha at the center",pixels[(16*32+16)*4+3] >>>;
