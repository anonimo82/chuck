// GLX-01.07: set the animation duration.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(64,48),"create a 64 by 48 canvas");
check(image.setTiming(image.fps(),2.5) && image.durationSeconds()==2.5,"set a 2.5-second timeline");
<<< "duration in seconds",image.durationSeconds() >>>;
