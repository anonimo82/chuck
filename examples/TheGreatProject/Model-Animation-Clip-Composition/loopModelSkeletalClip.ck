// BLD-47.03: wrap skeletal clip playback into its next repetition.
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
float pose[9];

check(rig.playAnimation(0,1) && rig.advanceAnimation(1.25) &&
      rig.exportPosedVertices(0,pose),"advance past the end of one cycle");
check(rig.playbackTime()==0.25 && pose[0]==0.5,"verify the result");
<<< "result",rig.playbackTime(),pose[0] >>>;
