// BLD-44.03: compare slope extension and endpoint hold.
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

driver.sample(curve,3,1)=>float a;
driver.sample(curve,3,0)=>float b;
check(a==12 && b==8,"verify the sampled values");
<<< "result",a,b >>>;
