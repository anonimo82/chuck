// GLX-14.06: sample a curve into the horizontal translation.
@import "VectorIO";
@import "KeyframeIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addRect(1,1,4,4,0xc05030,1.0),"create the source rectangle");
KeyframeCurve curve;
check(curve.add(0.0,0.0,"linear") && curve.add(2.0,20.0,"linear"),"create two automation keys");
curve.valueAt(1.0)=>float x;
check(image.translateShape(0,x,0.0),"apply the sampled horizontal translation");
int pixels[4096];
check(image.exportPixelsAt(32,32,1.0,pixels),"sample RGBA pixels");
check(pixels[(2*32+12)*4+3]==255,"locate the moved shape");
<<< "horizontal translation at one second",x >>>;
