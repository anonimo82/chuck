// GLX-25.04: choose render dimensions different from the canvas.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addRect(0,0,8,8,0xff0000,1.0),"draw a red square");

int pixels[64*64*4];
check(image.exportPixels(64,64,pixels),"render a double-resolution image");
check(pixels[(12*64+12)*4+3]==255 && pixels[(24*64+24)*4+3]==0,"verify the scaled drawing bounds");
<<< "output width and height in pixels",64,64 >>>;
