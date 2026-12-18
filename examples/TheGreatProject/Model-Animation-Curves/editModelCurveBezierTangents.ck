// BLD-44.01: change temporal tangents on a model channel.
@import "../../../tools/multimedia/model/ModelCurveDriver.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

KeyframeCurve curve;
check(curve.add(0,0,"linear") && curve.add(2,8,"linear"),"build a two-key translation curve");
ModelCurveDriver driver;

check(curve.setHandle(0,1,0.25,0.0) && curve.setHandle(1,0,0.75,0.0),"set outgoing and incoming curve handles");
driver.sample(curve,1,0)=>float x;
check(x>0 && x<4,"verify the sampled values");
<<< "result",x >>>;
