// BLD-33.01: sample seeded gradient noise at two model coordinates.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

ModelIO.sampleTextureField(0,@(0.25,0.5,0.75),123,0.0)=>float firstValue;
ModelIO.sampleTextureField(0,@(0.75,0.5,0.25),123,0.0)=>float otherValue;
check(firstValue>=0 && firstValue<=1 && firstValue!=otherValue,"verify the result");
<<< "result",firstValue,otherValue >>>;
