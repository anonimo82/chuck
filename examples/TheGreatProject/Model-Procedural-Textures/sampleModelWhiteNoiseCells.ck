// BLD-33.07: sample a seeded white-noise value shared by positions in one cell.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

ModelIO.sampleTextureField(6,@(0.25,0.5,0.75),123,0.0)=>float a;
ModelIO.sampleTextureField(6,@(0.9,0.9,0.9),123,0.0)=>float b;
ModelIO.sampleTextureField(6,@(1.25,0.5,0.75),123,0.0)=>float outside;
check(a==b && a!=outside,"verify the result");
<<< "result",a,b,outside >>>;
