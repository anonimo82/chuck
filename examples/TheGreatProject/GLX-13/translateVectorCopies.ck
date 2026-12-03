// GLX-13.02: repeat an object with a progressive translation.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addRect(1,1,4,4,0xc05030,1.0),"create the source rectangle");
int pixels[4096];
check(image.setRepeater([0],2,[7.0,6.0,0.0,1.0,1.0,0.0,0.0]),"configure the live repeater");
check(image.exportPixelsAt(32,32,0.0,pixels),"sample RGBA pixels");
check(pixels[(14*32+16)*4+3]==255 && pixels[(2*32+16)*4+3]==0,"verify the transformed copy position");
<<< "alpha at the copy and a control point",pixels[(14*32+16)*4+3],pixels[(2*32+16)*4+3] >>>;
