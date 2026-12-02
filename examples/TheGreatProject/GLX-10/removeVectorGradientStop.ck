// GLX-10.06: remove a stop by replacing the ordered stop table.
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
[0.0,16711680.0,1.0,0.5,65280.0,1.0,1.0,255.0,1.0] @=> float expanded[];
check(image.setGradient(0,0,0,axis,expanded),"create three stops");
[0.0,16711680.0,1.0,1.0,255.0,1.0] @=> float stops[];
check(image.setGradient(0,0,0,axis,stops) && image.gradientStopCount(0,0)==2,"retain just the endpoint stops");
<<< "remaining gradient stops",image.gradientStopCount(0,0) >>>;
