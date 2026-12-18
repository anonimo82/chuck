// GIM-36.06: snap an XY point to a rectangular grid.
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaGeometry guides;
check(guides.grid(8,10,0,0),"configure eight-by-ten spacing");
check(guides.snap(0,11)==8 && guides.snap(1,17)==20,"verify the geometry");
<<< "guide or grid values",guides.snap(0,11),guides.snap(1,17) >>>;
