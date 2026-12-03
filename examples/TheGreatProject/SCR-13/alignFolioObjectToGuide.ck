// SCR-13.02: align Folio Object To Guide.
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

<<< "left edge on guide", MediaGeometry.align(22,10,0.0) >>>;
