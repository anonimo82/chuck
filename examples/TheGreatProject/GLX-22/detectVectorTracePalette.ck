// GLX-22.05: derive a palette from visible pixel frequencies.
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
int colors[3];
check(image.detectTracePalette(source,1,colors)==2 &&
      colors[0]==0xfa0408 && colors[1]==0x0020f0,"list the more frequent red color first");
<<< "detected palette in frequency order",colors[0],colors[1] >>>;
