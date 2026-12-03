// GIM-36.10: anchor the center of a raster object to a guide.
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaGeometry.align(40,12,0.5)=>float left;
check(left==34 && left+6==40,"put the center on the guide");
<<< "left origin and aligned center",left,left+6 >>>;
