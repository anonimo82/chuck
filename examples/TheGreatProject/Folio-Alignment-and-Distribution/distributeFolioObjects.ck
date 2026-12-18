// SCR-14.03: distribute Folio Objects.
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

<<< "middle object's position", MediaGeometry.equalGapPosition(0,100,30,10,3,1) >>>;
