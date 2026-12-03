// SCR-12.01: make Folio Geometry Grid.
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaGeometry guides;
check(guides.grid(10,12,2,3),"set grid steps and origin");
<<< "snapped x and y", guides.snap(0,14), guides.snap(1,13) >>>;
