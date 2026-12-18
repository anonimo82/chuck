// BLD-43.04: interpolate translation at a chosen animation time.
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

Model3D mesh;
check(mesh.createBox(1,1,1) && driver.translate(mesh,0,curve,0.5,0),"apply the sampled curve to X");
check(curve.count()==2 && mesh.x()==2,"verify the sampled values");
<<< "result",curve.count(),mesh.x() >>>;
