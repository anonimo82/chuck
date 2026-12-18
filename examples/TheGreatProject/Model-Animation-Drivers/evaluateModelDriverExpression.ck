// BLD-45.02: derive one model parameter from another using ChucK.
@import "../../../tools/multimedia/model/ModelCurveDriver.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
check(mesh.createBox(1,1,1),"create a generated model");

mesh.x(2.0);
mesh.y(mesh.x()*mesh.x()+1.0);
check(mesh.y()==5,"verify the sampled values");
<<< "result",mesh.x(),mesh.y() >>>;
