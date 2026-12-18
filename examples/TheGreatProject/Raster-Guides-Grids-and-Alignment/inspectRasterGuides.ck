// GIM-36.04: read a guide axis and its resolved coordinate.
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaGeometry guides;
check(guides.addGuide(1,25,1) && guides.addGuide(0,12,0),"add two guide types");
check(guides.guideCount()==2 && guides.guideAxis(0)==1 && guides.guidePosition(0,80)==20,"verify the geometry");
<<< "guide or grid values",guides.guideCount(),guides.guideAxis(0),guides.guidePosition(0,80) >>>;
