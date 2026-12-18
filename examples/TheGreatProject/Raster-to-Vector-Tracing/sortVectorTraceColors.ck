// GLX-22.08: order detected palette colors by packed RGB.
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
int palette[2];
check(image.detectTracePalette(source,1,palette)==2,"detect the visible colors");
palette.sort();
check(palette[0]<palette[1],"sort the packed colors in ascending order");
<<< "sorted colors",palette[0],palette[1] >>>;
