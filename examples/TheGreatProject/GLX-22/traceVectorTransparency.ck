// GLX-22.03: trace a single-color silhouette from visible pixels.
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
check(image.tracePixels(2,2,source,palette,1,128,0,0,1,0x00ff00),"trace the alpha silhouette in green");
int traced[16];
check(image.exportPixels(2,2,traced),"render the traced result");
check(traced[1]==255 && traced[3]==255 && traced[15]==0,"preserve the transparent corner");
<<< "alpha of a visible pixel and transparent corner",traced[3],traced[15] >>>;
