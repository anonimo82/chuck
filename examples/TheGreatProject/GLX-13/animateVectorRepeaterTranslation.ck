// GLX-13.06: animate the spacing between repeated objects.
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
check(image.setRepeater([0],1,[8.0,0.0,0.0,1.0,1.0,0.0,0.0]),"create one repeated shape");
check(image.setRepeaterCurve([0],1,me.dir()+"../data/vector-motion.curve"),"animate horizontal spacing");
check(image.exportPixelsAt(32,32,0.0,pixels),"sample RGBA pixels");
check(pixels[(2*32+18)*4+3]==0,"start with overlapping shapes");
check(image.exportPixelsAt(32,32,1.0,pixels),"sample RGBA pixels");
check(pixels[(2*32+18)*4+3]==255,"move the copy sixteen pixels");
<<< "alpha at the copy's final location",pixels[(2*32+18)*4+3] >>>;
