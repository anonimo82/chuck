// GIM-09.06: smooth an isolated control-point displacement.
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaDeformation2D field;
check(field.configure(3,3,0,0,10,10),"configure a three-by-three control grid");
check(field.setPoint(1,1,9,18) && field.smooth(10,10,5,1),"edit the displacement field");
check(field.pointX(1,1)==1 && field.pointY(1,1)==2,"verify the sampled displacements");
<<< "measured displacement values",field.pointX(1,1),field.pointY(1,1) >>>;
