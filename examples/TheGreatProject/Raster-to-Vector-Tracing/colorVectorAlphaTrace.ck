// GLX-22.11: choose the color of an alpha trace.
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
int palette[0];
check(image.tracePixels(3,1,source,palette,1,1,0,0,1,0x00ff00),"trace the selected coverage");
int traced[12];
check(image.exportPixels(3,1,traced),"render the traced result");
check(traced[1]==255 && traced[0]==0 && traced[3]==255,"color the silhouette green");
<<< "green channel and alpha",traced[1],traced[3] >>>;
