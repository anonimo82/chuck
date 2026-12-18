// BLD-33.04: sample mortar and brick interior values.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

ModelIO.sampleTextureField(3,@(0,0.5,0),0,0.1)=>float mortar;
ModelIO.sampleTextureField(3,@(0.5,0.5,0),0,0.1)=>float brick;
check(mortar==0 && brick==1,"verify the result");
<<< "result",mortar,brick >>>;
