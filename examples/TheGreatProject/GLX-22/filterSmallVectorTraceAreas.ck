// GLX-22.15: drop disconnected regions below the chosen area.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
[255,0,0,255,255,0,0,0,255,0,0,255,255,0,0,255] @=> int source[];
int palette[0];
check(image.tracePixels(4,1,source,palette,1,1,0,0,2,0x00ff00),"trace the selected coverage");
int result[16];
check(image.exportPixels(4,1,result) && result[3]==0 && result[11]==255,"retain the connected pair");
<<< "alpha of the isolated pixel and connected pair",result[3],result[11] >>>;
