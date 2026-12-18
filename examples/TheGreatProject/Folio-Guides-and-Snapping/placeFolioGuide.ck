// SCR-13.01: place Folio Guide.
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaGeometry guides;
check(guides.addGuide(0,22,0),"insert a vertical guide");
<<< "guide position on a 100-pixel page", guides.guidePosition(0,100) >>>;
