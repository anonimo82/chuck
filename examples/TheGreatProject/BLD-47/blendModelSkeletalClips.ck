// BLD-47.02: blend two compatible poses at an explicit weight.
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
check(rig.addAnimation(0,"hold",[0.0,1.0],
    [10.0,0.0,0.0,0.0,0.0,0.0, 0.0,0.0,0.0,0.0,0.0,0.0,
     10.0,0.0,0.0,0.0,0.0,0.0, 0.0,0.0,0.0,0.0,0.0,0.0])==1,
    "add a companion clip on the same bones");
float pose[9];

check(rig.blendAnimations(0,0.5,1,0.5,0.25,0) &&
      rig.exportPosedVertices(0,pose),"mix 75 percent travel and 25 percent hold");
check(pose[0]==3.25,"verify the result");
<<< "result",pose[0] >>>;
