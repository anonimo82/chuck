// GIM-36.09: anchor the right edge of a raster object to a guide.
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaGeometry.align(40,12,1.0)=>float left;
check(left==28 && left+12==40,"put the right edge on the guide");
<<< "left origin and aligned right edge",left,left+12 >>>;
