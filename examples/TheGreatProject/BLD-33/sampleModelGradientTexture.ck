// BLD-33.06: sample a scalar gradient at two positions.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

ModelIO.sampleTextureField(5,@(0.25,0,0),0,0.0)=>float a;
ModelIO.sampleTextureField(5,@(0.75,0,0),0,0.0)=>float b;
check(a==0.25 && b==0.75,"verify the result");
<<< "result",a,b >>>;
