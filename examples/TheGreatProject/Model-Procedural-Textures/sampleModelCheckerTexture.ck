// BLD-33.05: sample alternating 3D checker cells.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

ModelIO.sampleTextureField(4,@(-0.1,0,0),0,0.0)=>float a;
ModelIO.sampleTextureField(4,@(0.1,0,0),0,0.0)=>float b;
check(a==1 && b==0,"verify the result");
<<< "result",a,b >>>;
