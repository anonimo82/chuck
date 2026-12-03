// GIM-36.05: remove one guide and let remaining indices shift.
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaGeometry guides;
check(guides.addGuide(1,20,0) && guides.addGuide(0,12,0) &&
      guides.removeGuide(0),"remove the first guide");
check(guides.guideCount()==1 && guides.guideAxis(0)==0,"verify the geometry");
<<< "guide or grid values",guides.guideCount(),guides.guidePosition(0,32) >>>;
