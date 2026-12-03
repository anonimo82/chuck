// BLD-33.08: compare the phase of a Magic field at one position.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

ModelIO.sampleTextureField(7,@(0.25,0.5,0.75),123,0.0)=>float a;
ModelIO.sampleTextureField(7,@(0.25,0.5,0.75),123,1.0)=>float b;
check(a>=0 && a<=1 && a!=b,"verify the result");
<<< "result",a,b >>>;
