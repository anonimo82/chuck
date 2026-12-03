// BLD-46.03: sample the same clip at two times on independent model snapshots.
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

Model3D copy;
float pose[9];
float other[9];
check(copy.copyFrom(rig) && rig.sampleAnimation(0,0.25,0) && copy.sampleAnimation(0,0.75,0),"sample each snapshot at its own time");
check(rig.exportPosedVertices(0,pose) && copy.exportPosedVertices(0,other),"read both poses");
check(pose[0]==0.5 && other[0]==1.5,"verify the result");
<<< "result",pose[0],other[0] >>>;
