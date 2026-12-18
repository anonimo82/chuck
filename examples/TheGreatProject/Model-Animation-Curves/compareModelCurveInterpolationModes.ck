// BLD-44.02: compare linear and smooth model channel interpolation.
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

KeyframeCurve smooth;
check(smooth.add(0,0,"smooth") && smooth.add(2,8,"linear"),"build a smoothstep curve on the same keys");
driver.sample(curve,0.5,0)=>float linearValue;
driver.sample(smooth,0.5,0)=>float smoothValue;
check(linearValue==2 && smoothValue==1.25,"verify the sampled values");
<<< "result",linearValue,smoothValue >>>;
