// BLD-15.02: sample a rational quadratic arc with a weighted middle point.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

[@(1,0,0),@(1,1,0),@(0,1,0)] @=> vec3 controls[];
vec3 samples[3];
check(ModelIO.sampleNurbs(controls,[1.0,Math.sqrt(0.5),1.0],[0.0,0.0,0.0,1.0,1.0,1.0],2,samples),"sample a clamped quarter circle");
check(Math.fabs(samples[1].x-Math.sqrt(0.5))<0.00001 && Math.fabs(samples[1].y-samples[1].x)<0.00001,"verify the geometry");
<<< "result",samples[1] >>>;
