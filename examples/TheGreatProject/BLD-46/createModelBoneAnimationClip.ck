// BLD-46.01: create and sample a keyframed skeletal clip.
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

check(rig.sampleAnimation(0,0.5,0) && rig.exportPosedVertices(0,pose),"evaluate the clip midpoint");
check(rig.animations()==1 && rig.animationDuration(0)==1 && pose[0]==1,"verify the result");
<<< "result",rig.animationDuration(0),pose[0] >>>;
