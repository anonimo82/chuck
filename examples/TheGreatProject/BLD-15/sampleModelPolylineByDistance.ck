// BLD-15.03: sample a polyline by its cumulative length.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

[@(0,0,0),@(0,0,1),@(3,0,1)] @=> vec3 controls[];
vec3 samples[3];
check(ModelIO.samplePolyline(controls,samples),"split the four-unit path at equal distances");
check(samples[1]==@(1,0,1) && samples[2]==@(3,0,1),"verify the geometry");
<<< "result",samples[0],samples[1],samples[2] >>>;
