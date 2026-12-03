// GLX-10.05: insert a new color stop into an ordered stop table.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addRect(0,0,32,32,0xc05030,1.0),"create a rectangle");
[0.0,0.0,1.0,0.0] @=> float axis[];
[0.0,16711680.0,1.0,1.0,255.0,1.0] @=> float stops[];
check(image.setGradient(0,0,0,axis,stops),"apply a linear red-to-blue fill");
[0.0,16711680.0,1.0,0.5,65280.0,1.0,1.0,255.0,1.0] @=> float expanded[];
check(image.setGradient(0,0,0,axis,expanded) && image.gradientStopCount(0,0)==3,"add a green stop halfway along the axis");
<<< "fill gradient stops",image.gradientStopCount(0,0) >>>;
