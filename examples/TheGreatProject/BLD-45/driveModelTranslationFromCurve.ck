// BLD-45.01: connect a scalar curve explicitly to a model axis.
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
check(mesh.createBox(1,1,1) && driver.translate(mesh,2,curve,1,0),"sample and apply a curve on the Z axis");
check(mesh.z()==4 && mesh.x()==0,"verify the sampled values");
<<< "result",mesh.x(),mesh.z() >>>;
