// GLX-22.06: count detected visible colors within the palette capacity.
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
int colors[4];
image.detectTracePalette(source,1,colors)=>int count;
check(count==2 && colors[2]==-1,"exclude the transparent color and identify unused slots");
<<< "visible color count",count >>>;
