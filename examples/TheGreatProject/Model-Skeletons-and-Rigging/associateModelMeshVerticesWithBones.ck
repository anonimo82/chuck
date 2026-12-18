// BLD-48.04: assign distinct bone influences to the mesh vertices.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D rig;
check(rig.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]),"create the skin mesh");
float pose[9];

check(rig.setSkin(0,2,[1.0,0.0,0.0,1.0,1.0,0.0]) &&
      rig.setBonePose(0,1,0,2,0,0,0,0),"associate one vertex with a translated bone");
check(rig.exportPosedVertices(0,pose),"evaluate the vertex associations");
check(pose[1]==0 && pose[4]==2 && pose[7]==1,"verify the result");
<<< "result",pose[1],pose[4],pose[7] >>>;
