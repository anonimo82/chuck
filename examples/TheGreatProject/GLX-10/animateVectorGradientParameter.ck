// GLX-10.11: animate the opacity of a gradient stop.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addRect(0,0,32,32,0xc05030,1.0),"create a rectangle");
[0.0,0.0,1.0,0.0] @=> float axis[];
[0.0,16711680.0,1.0,1.0,255.0,1.0] @=> float stops[];
check(image.setGradient(0,0,0,axis,stops),"apply a linear red-to-blue fill");
int pixels[4096];
check(image.setGradientCurve([0],0,0,4,me.dir()+"../data/vector-unit-rise.curve"),"animate the red stop alpha");
check(image.exportPixelsAt(32,32,0.0,pixels),"sample the transparent stop");
pixels[(16*32+2)*4+3]=>int earlyAlpha;
check(image.exportPixelsAt(32,32,2.0,pixels) && pixels[(16*32+2)*4+3]==255 && earlyAlpha<32,
      "sample near the stop after its fade-in");
<<< "alpha near the stop before and after the fade",earlyAlpha,pixels[(16*32+2)*4+3] >>>;
