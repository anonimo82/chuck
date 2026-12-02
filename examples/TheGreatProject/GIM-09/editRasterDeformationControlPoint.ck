// GIM-09.09: write and read a specific grid control point.
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaDeformation2D field;
check(field.configure(3,3,0,0,10,10),"configure a three-by-three control grid");
check(field.setPoint(2,0,-3,6),"edit the displacement field");
check(field.pointX(2,0)==-3 && field.pointY(2,0)==6,"verify the sampled displacements");
<<< "measured displacement values",field.pointX(2,0),field.pointY(2,0) >>>;
