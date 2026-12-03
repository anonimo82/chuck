// BLD-44.06: compose a sampled curve with a scale and offset.
@import "../../../tools/multimedia/model/ModelCurveDriver.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


class Amplify extends ModelCurveDriver {
    fun float modify(float value, float seconds) { return 2*value+1; }
}
KeyframeCurve curve;
check(curve.add(0,0,"linear") && curve.add(2,8,"linear"),"build a two-key translation curve");
Amplify modifier;
check(modifier.sample(curve,1,0)==9,"verify the sampled values");
<<< "result",modifier.sample(curve,1,0) >>>;
