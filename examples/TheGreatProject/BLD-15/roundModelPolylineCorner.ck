// BLD-15.06: round an interior polyline corner with a quadratic arc.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

[@(0,0,0),@(2,0,0),@(2,0,2)] @=> vec3 controls[];
vec3 rounded[5];
check(ModelIO.roundPolyline(controls,0.5,2,rounded),"round the corner at half-unit setback");
check(rounded[1].x==1.5 && rounded[2]==@(1.875,0,0.125) && rounded[3].z==0.5,"verify the geometry");
<<< "result",rounded[1],rounded[2],rounded[3] >>>;
