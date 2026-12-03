// GLX-01.06: set frames per second.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(64,48),"create a 64 by 48 canvas");
check(image.setTiming(30,2.5) && image.fps()==30,"set a 30 fps timeline");
<<< "frames per second",image.fps() >>>;
