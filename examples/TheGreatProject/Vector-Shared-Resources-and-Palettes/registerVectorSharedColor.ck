// GLX-23.01: register a shared color resource.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
image.createSharedColor(0x00ff00,1.0)=>int paintId;
check(paintId>=0,"register a green paint resource");
float color[2];
check(image.getSharedColor(paintId,color) && color[0]==0x00ff00 && color[1]==1.0,"read the shared paint values");
<<< "packed RGB and alpha",color[0] $ int,color[1] >>>;
