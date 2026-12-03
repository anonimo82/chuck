// BLD-24.02: sample placements with a minimum separation.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

vec3 points[8];
check(ModelIO.sampleBoxPlacements(@(0,0,0),@(4,4,0),123,0.4,points),"sample a planar region with a minimum gap");
for(0=>int i;i<points.size();i++) for(i+1=>int j;j<points.size();j++)
    check((points[i]-points[j]).magnitude()>=0.39999,"check every point pair");
<<< "separated positions",points.size() >>>;
