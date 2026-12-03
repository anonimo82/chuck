// GIM-36.02: add a vertical guide at X = 24.
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaGeometry guides;
check(guides.addGuide(0,24,0),"add a constant vertical guide");
check(guides.guideAxis(0)==0 && guides.guidePosition(0,64)==24,"verify the geometry");
<<< "guide or grid values",guides.guidePosition(0,64) >>>;
