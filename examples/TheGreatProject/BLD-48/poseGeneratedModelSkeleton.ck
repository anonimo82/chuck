// BLD-48.03: set a bone local pose without changing the bind vertices.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D rig;
check(rig.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]),"create the skin mesh");
check(rig.setSkin(0,2,[1.0,0.0,0.0,1.0,1.0,0.0]) &&
      rig.setBoneParent(0,1,0),"generate two hierarchical bones");
float pose[9];

check(rig.setBonePose(0,0,1,0,0,0,0,0) && rig.exportPosedVertices(0,pose),"translate the parent bone and evaluate the skin");
check(pose[0]==1 && pose[3]==2 && rig.vertexAt(0,0,0)==0,"verify the result");
<<< "result",pose[0],pose[3],rig.vertexAt(0,0,0) >>>;
