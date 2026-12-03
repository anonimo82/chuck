// SCR-14.02: right Align Folio Object.
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

<<< "left edge when the right edge aligns at 22", MediaGeometry.align(22,10,1.0) >>>;
