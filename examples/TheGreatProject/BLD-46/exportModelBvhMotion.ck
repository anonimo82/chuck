// BLD-46.05: write a generated skeletal clip to BVH and read it back.
// Arguments: unused output path ending in .bvh.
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
check(rig.addAnimation(0,"travel",[0.0,1.0],
    [0.0,0.0,0.0,0.0,0.0,0.0, 0.0,0.0,0.0,0.0,0.0,0.0,
     2.0,0.0,0.0,0.0,0.0,0.0, 0.0,1.0,0.0,0.0,0.0,90.0])==0,
    "build a one-second keyframed bone clip");

check(me.args()==1,"supply an unused .bvh output path");
rig.boneNodeIndex(0,0)=>int rootBone;
check(rootBone>=0 && rig.saveBvh(rootBone,0,4,me.arg(0)),"export the clip at four frames per second");
Model3D recovered;
float matrix[16];
check(recovered.load(me.arg(0)) && recovered.sampleAnimation(0,0.5,0) &&
      recovered.exportNodeLocalMatrix(0,matrix),"read the sampled motion back");
check(Math.fabs(matrix[3]-1)<0.0001,"verify the result");
<<< "result",matrix[3] >>>;
