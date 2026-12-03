// BLD-33.02: sample distance-based Voronoi fields with two seeds.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

ModelIO.sampleTextureField(1,@(0.25,0.5,0.75),123,0.0)=>float firstValue;
ModelIO.sampleTextureField(1,@(0.25,0.5,0.75),124,0.0)=>float otherValue;
check(firstValue>=0 && firstValue<=1 && firstValue!=otherValue,"verify the result");
<<< "result",firstValue,otherValue >>>;
