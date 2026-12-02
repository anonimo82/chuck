// GLX-22.02: trace contours using exact visible input colors.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
[250,4,8,255,250,4,8,255,0,32,240,255,15,200,30,0] @=> int source[];
int palette[0];
check(image.tracePixels(2,2,source,palette,0,1,0,0,1,0),"trace native colors without quantizing");
int traced[16];
check(image.exportPixels(2,2,traced),"render the traced result");
check(traced[0]==250 && traced[2]==8 && traced[10]==240,"preserve the exact visible colors");
<<< "preserved red and blue channel values",traced[0],traced[10] >>>;
