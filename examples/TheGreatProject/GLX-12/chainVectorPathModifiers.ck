// GLX-12.07: apply trim and zigzag in sequence.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addPath("M 4 8 L 28 8 L 28 24 L 4 24 Z",0xc05030,1.0),"create the path");
int pixels[4096];

image.getPath(0)=>string original;
check(image.setPathModifiers([0],[0.0,0.0,0.5,0.0,16.0,1.0,2.0,2.0,0.0,16.0]),"attach trim then zigzag");
check(image.exportPixelsAt(32,32,0.0,pixels),"sample RGBA pixels");
check(image.getPath(0)==original,"keep the editable path intact");
0=>int painted;
for(3=>int i;i<pixels.size();4+=>i) if(pixels[i]>0) painted++;
check(painted>0,"render a visible modified path");
<<< "painted pixels from the modifier chain",painted >>>;
