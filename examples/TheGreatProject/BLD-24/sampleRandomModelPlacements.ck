// BLD-24.01: sample reproducible random placements inside a volume.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

vec3 points[8], replay[8];
check(ModelIO.sampleBoxPlacements(@(0,0,0),@(2,3,4),123,0.0,points) &&
      ModelIO.sampleBoxPlacements(@(0,0,0),@(2,3,4),123,0.0,replay),"sample the same seed twice");
for(0=>int i;i<points.size();i++) {
    check(points[i]==replay[i] && points[i].x>=0 && points[i].x<=2 &&
          points[i].y>=0 && points[i].y<=3 && points[i].z>=0 && points[i].z<=4,"check replay and bounds");
}
<<< "first two placements",points[0],points[1] >>>;
