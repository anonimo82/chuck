// BLD-49.03: solve a two-link planar chain with a chosen bend direction.
@import "../../../tools/multimedia/model/ModelPlanarIK.ck";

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

check(ModelPlanarIK.solve(rig,0,2,@(1.0,-1.0),-1,@(-180,180),@(-180,0)) &&
      rig.exportNodeWorldMatrix(tip,matrix),"choose the downward elbow solution");
check(Math.fabs(matrix[3]-1)<0.00001 && Math.fabs(matrix[7]+1)<0.00001,"verify the result");
<<< "result",matrix[3],matrix[7] >>>;
