// GIM-09.07: erase field changes only near one grid point.
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaDeformation2D field;
check(field.configure(3,3,0,0,10,10),"configure a three-by-three control grid");
check(field.setPoint(1,1,6,3) && field.setPoint(0,1,2,3) && field.erase(10,10,5,1),"edit the displacement field");
check(field.pointX(1,1)==0 && field.pointX(0,1)==2,"verify the sampled displacements");
<<< "measured displacement values",field.pointX(1,1),field.pointX(0,1) >>>;
