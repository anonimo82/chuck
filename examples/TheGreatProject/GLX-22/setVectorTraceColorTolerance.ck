// GLX-22.09: compare two color tolerances.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
[250,4,8,255,0,32,240,255,15,200,30,0] @=> int source[];
[0xff0000,0x0000ff] @=> int palette[];

check(image.tracePixels(3,1,source,palette,0,1,0,2,1,0),"trace with a narrow color tolerance");
int traced[12];
check(image.exportPixels(3,1,traced),"render the traced result");
traced[3]=>int narrowAlpha;
check(image.tracePixels(3,1,source,palette,0,1,0,40,1,0) &&
      image.exportPixels(3,1,traced) && narrowAlpha==0 && traced[3]==255 && traced[0]==255,"match the palette only at the wider tolerance");
<<< "alpha with narrow and wide tolerances",narrowAlpha,traced[3] >>>;
