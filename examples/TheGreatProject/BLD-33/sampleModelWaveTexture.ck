// BLD-33.03: sample the crest and trough of a sinusoidal field.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

ModelIO.sampleTextureField(2,@(0.25,0,0),0,0.0)=>float crest;
ModelIO.sampleTextureField(2,@(0.75,0,0),0,0.0)=>float trough;
check(crest==1 && trough==0,"verify the result");
<<< "result",crest,trough >>>;
