// GIM-36.07: shift the grid origin while retaining its spacing.
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaGeometry guides;
check(guides.grid(8,8,2,3),"configure a two-by-three origin offset");
check(guides.snap(0,8)==10 && guides.snap(1,8)==11,"verify the geometry");
<<< "guide or grid values",guides.snap(0,8),guides.snap(1,8) >>>;
