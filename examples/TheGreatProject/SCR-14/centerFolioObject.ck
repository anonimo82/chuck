// SCR-14.01: center Folio Object.
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

<<< "left edge for a centered ten-pixel object", MediaGeometry.align(22,10,0.5) >>>;
