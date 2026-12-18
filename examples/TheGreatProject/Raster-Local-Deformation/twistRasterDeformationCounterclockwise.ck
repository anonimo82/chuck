// GIM-09.05: rotate a local field counterclockwise in image coordinates.
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaDeformation2D field;
check(field.configure(3,3,0,0,10,10),"configure a three-by-three control grid");
check(field.twist(10,10,20,-pi),"edit the displacement field");
check(Math.fabs(field.pointY(2,1)+10)<0.00001,"verify the sampled displacements");
<<< "measured displacement values",field.pointX(2,1),field.pointY(2,1) >>>;
