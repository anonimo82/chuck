// SCR-13.03: snap Folio Coordinate.
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaGeometry guides;
check(guides.grid(10,10,0,0),"define regular guides");
<<< "unsnapped and snapped x", 17, guides.snap(0,17) >>>;
