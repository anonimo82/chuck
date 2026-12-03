// BLD-49.02: move an end effector to a three-dimensional target.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D rig;
check(rig.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]) &&
      rig.setSkin(0,3,[1.0,0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0]),"generate a three-bone rig");
check(rig.setBoneParent(0,1,0) && rig.setBoneParent(0,2,1) &&
      rig.setBonePose(0,1,1,0,0,0,0,0) && rig.setBonePose(0,2,1,0,0,0,0,0),"build two unit-length links");
rig.boneNodeIndex(0,2)=>int tip;
float matrix[16];

@(0.7,0.8,0.6)=>vec3 target;
check(rig.solveIK(0,0,2,target,128,0.0001) && rig.exportNodeWorldMatrix(tip,matrix),"solve the generated chain");
@(matrix[3],matrix[7],matrix[11])=>vec3 reached;
check((reached-target).magnitude()<0.00011,"verify the result");
<<< "result",target,reached >>>;
