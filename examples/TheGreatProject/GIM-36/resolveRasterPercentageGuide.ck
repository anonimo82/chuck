// GIM-36.03: resolve one percentage guide against two canvas sizes.
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaGeometry guides;
check(guides.addGuide(0,25,1),"add a guide at 25 percent");
check(guides.guidePosition(0,80)==20 && guides.guidePosition(0,160)==40,"verify the geometry");
<<< "guide or grid values",guides.guidePosition(0,80),guides.guidePosition(0,160) >>>;
