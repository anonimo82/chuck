// GLX-08.01: apply a uniform RGB fill.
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
check(image.setShapeFill(0,0x3366cc,1.0),"apply a blue fill");
check(image.exportPixels(32,32,pixels),"render RGBA pixels");
check(pixels[(16*32+16)*4]==51 && pixels[(16*32+16)*4+2]==204,"read the RGB fill");
<<< "fill RGB",pixels[(16*32+16)*4],pixels[(16*32+16)*4+1],pixels[(16*32+16)*4+2] >>>;
