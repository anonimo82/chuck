// BLD-15.01: sample a cubic Bézier curve in three dimensions.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

[@(0,0,0),@(0,2,0),@(2,2,2),@(2,0,2)] @=> vec3 controls[];
vec3 samples[3];
check(ModelIO.sampleBezier(controls,samples),"sample both endpoints and the midpoint");
check(samples[1]==@(1,1.5,1) && samples[2]==@(2,0,2),"verify the geometry");
<<< "result",samples[0],samples[1],samples[2] >>>;
