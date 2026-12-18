// BLD-43.02: remove an intermediate translation key.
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
check(curve.insert(1,6,"linear") && curve.remove(1),"remove the middle key");
Model3D mesh;
check(mesh.createBox(1,1,1) && driver.translate(mesh,0,curve,1,0),"apply the sampled curve to X");
check(curve.count()==2 && mesh.x()==4,"verify the sampled values");
<<< "result",curve.count(),mesh.x() >>>;
