// GLX-22.07: edit a trace palette before applying it.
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
0xff00ff=>palette[0];
check(image.tracePixels(3,1,source,palette,0,1,0,255,1,0),"trace using the edited palette");
int traced[12];
check(image.exportPixels(3,1,traced),"render the traced result");
check(traced[0]==255 && traced[2]==255,"map the near-red input to magenta");
<<< "traced red and blue channels",traced[0],traced[2] >>>;
