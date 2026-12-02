// GIM-09.08: interpolate displacement between neighboring grid positions.
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaDeformation2D field;
check(field.configure(3,3,0,0,10,10),"configure a three-by-three control grid");
check(field.setPoint(1,1,8,4),"edit the displacement field");
check(field.sampleX(5,5)==2 && field.sampleY(5,5)==1,"verify the sampled displacements");
<<< "measured displacement values",field.sampleX(5,5),field.sampleY(5,5) >>>;
