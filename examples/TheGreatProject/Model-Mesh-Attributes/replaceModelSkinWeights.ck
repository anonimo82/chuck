// BLD-22.03: replace dense weights while retaining the existing bone pose.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
check(mesh.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,0.0,2.0,0.0],[0,1,2]),"create a planar triangle");
check(mesh.setSkin(0,2,[1.0,0.0,0.0,1.0,0.5,0.5]) &&
      mesh.setBonePose(0,1,0,2,0,0,0,0),"create a generated skeleton with a translated bone");
check(mesh.setSkinWeights(0,[0.25,0.75,0.0,1.0,0.5,0.5]),"change the first vertex influences");
float posed[9];
check(mesh.exportPosedVertices(0,posed),"evaluate the existing pose with the new weights");
check(posed[1]==1.5 && mesh.bones(0)==2,"verify the result");
<<< "result",posed[1],mesh.bones(0) >>>;
