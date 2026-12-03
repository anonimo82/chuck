// GLX-13.04: scale successive copies around a shared anchor.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addRect(2,2,2,2,0xc05030,1.0),"create the source rectangle");
int pixels[4096];
check(image.setRepeater([0],2,[0.0,0.0,0.0,2.0,2.0,0.0,0.0]),"configure the live repeater");
check(image.exportPixelsAt(32,32,0.0,pixels),"sample RGBA pixels");
check(pixels[(12*32+12)*4+3]==255 && pixels[(12*32+5)*4+3]==0,"verify the transformed copy position");
<<< "alpha at the copy and a control point",pixels[(12*32+12)*4+3],pixels[(12*32+5)*4+3] >>>;
