// BLD-44.04: compare wrapping and ping-pong curve repetition.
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

driver.sample(curve,2.5,2)=>float a;
driver.sample(curve,2.5,3)=>float b;
check(a==2 && b==6,"verify the sampled values");
<<< "result",a,b >>>;
