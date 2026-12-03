// BLD-46.02: store independent bone clips by name.
@import "../../../tools/multimedia/model/ModelClipLibrary.ck";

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

ModelClipLibrary library;
check(library.add("Travel",rig,0) && library.add("Hold",rig,1),"store two names referencing independent snapshots");
check(rig.createBox(1,1,1),"replace the original source model");
Model3D result;
float pose[9];
check(library.sample(result,"Hold",0.5,0) && result.exportPosedVertices(0,pose),"sample the retained clip");
check(library.indexOf("Travel")==0 && pose[0]==10,"verify the result");
<<< "result",library.indexOf("Travel"),pose[0] >>>;
