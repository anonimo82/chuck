// GIM-09.03: create inward radial displacement.
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaDeformation2D field;
check(field.configure(3,3,0,0,10,10),"configure a three-by-three control grid");
check(field.radial(10,10,20,-1),"edit the displacement field");
check(field.pointX(2,1)==-5 && field.pointX(0,1)==5,"verify the sampled displacements");
<<< "measured displacement values",field.pointX(0,1),field.pointX(2,1) >>>;
