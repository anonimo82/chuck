// GIM-36.08: configure different grid spacing for each axis.
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaGeometry guides;
check(guides.grid(5,12,0,0),"set five-pixel X and twelve-pixel Y spacing");
check(guides.snap(0,13)==15 && guides.snap(1,13)==12,"verify the geometry");
<<< "guide or grid values",guides.snap(0,13),guides.snap(1,13) >>>;
