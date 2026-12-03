// GLX-13.03: rotate each copy progressively around the canvas center.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addRect(23,14,4,4,0xc05030,1.0),"create the source rectangle");
int pixels[4096];
check(image.setRepeater([0],2,[0.0,0.0,90.0,1.0,1.0,16.0,16.0]),"configure the live repeater");
check(image.exportPixelsAt(32,32,0.0,pixels),"sample RGBA pixels");
check(pixels[(16*32+7)*4+3]==255 && pixels[(7*32+16)*4+3]==0,"verify the transformed copy position");
<<< "alpha at the copy and a control point",pixels[(16*32+7)*4+3],pixels[(7*32+16)*4+3] >>>;
