// GLX-22.01: match pixels to the nearest supplied palette color.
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
check(image.tracePixels(2,2,source,[0xff0000,0x0000ff],0,1,0,40,1,0),"trace using two palette colors");
int traced[16];
check(image.exportPixels(2,2,traced),"render the traced result");
check(traced[0]==255 && traced[2]==0 && traced[10]==255,"match the visible near-red and near-blue pixels");
<<< "traced red and blue channel values",traced[0],traced[10] >>>;
