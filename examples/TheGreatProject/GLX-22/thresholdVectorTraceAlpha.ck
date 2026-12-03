// GLX-22.13: trace only pixels meeting the alpha threshold.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
[255,0,0,127,255,0,0,128,255,0,0,255] @=> int source[];
int palette[0];
check(image.tracePixels(3,1,source,palette,1,128,0,0,1,0x00ff00),"trace the selected coverage");
int traced[12];
check(image.exportPixels(3,1,traced),"render the traced result");
check(traced[3]==0 && traced[7]==255,"apply the inclusive alpha threshold");
<<< "alpha below and at the threshold",traced[3],traced[7] >>>;
