// GIM-36.01: add a horizontal guide at Y = 18.
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaGeometry guides;
check(guides.addGuide(1,18,0),"add a constant horizontal guide");
check(guides.guideAxis(0)==1 && guides.guidePosition(0,48)==18,"verify the geometry");
<<< "guide or grid values",guides.guidePosition(0,48) >>>;
