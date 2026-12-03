// BLD-50.07: apply a sampled curve to one local position axis.
@import "../../../tools/multimedia/model/ModelTransformConstraints.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GGen driven;
KeyframeCurve curve;
ModelCurveDriver driver;
driven.pos(@(1,2,3));
check(curve.add(0,0,"linear") && curve.add(1,8,"linear") &&
      ModelTransformConstraints.curvePosition(driven,1,driver,curve,0.5,0),"apply the curve to local Y");
check(driven.pos()==@(1,4,3),"verify the result");
<<< "result",driven.pos() >>>;
