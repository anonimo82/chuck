// GIM-09.01: add a local displacement with radial falloff.
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaDeformation2D field;
check(field.configure(3,3,0,0,10,10),"configure a three-by-three control grid");
check(field.move(10,10,15,6,-3),"edit the displacement field");
check(field.pointX(1,1)==6 && Math.fabs(field.pointX(0,1)-2)<0.00001,"verify the sampled displacements");
<<< "measured displacement values",field.pointX(1,1),field.pointX(0,1) >>>;
