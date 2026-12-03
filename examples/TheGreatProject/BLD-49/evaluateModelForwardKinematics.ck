// BLD-49.01: evaluate the chain tip after rotating the parent joint.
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

check(rig.setBonePose(0,0,0,0,0,0,0,90) && rig.exportNodeWorldMatrix(tip,matrix),"rotate the root and read the chain tip");
check(Math.fabs(matrix[3])<0.00001 && Math.fabs(matrix[7]-2)<0.00001,"verify the result");
<<< "result",matrix[3],matrix[7] >>>;
