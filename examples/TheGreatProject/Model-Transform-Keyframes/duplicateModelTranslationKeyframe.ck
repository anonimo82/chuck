// BLD-43.03: extend a translation hold by duplicating a key.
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
check(curve.duplicateKey(1,3),"duplicate the last key at a later time");
Model3D mesh;
check(mesh.createBox(1,1,1) && driver.translate(mesh,0,curve,2.5,0),"apply the sampled curve to X");
check(curve.keyTime(2)==3 && mesh.x()==8,"verify the sampled values");
<<< "result",curve.count(),mesh.x() >>>;
