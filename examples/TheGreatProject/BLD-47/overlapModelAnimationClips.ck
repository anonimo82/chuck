// BLD-47.01: evaluate an overlap on a timeline with a chosen blend weight.
@import "../../../tools/multimedia/model/ModelClipSchedule.ck";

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

ModelClipSchedule schedule;
check(schedule.add(0,0,2,0,1,1)==0 && schedule.add(1,1,1.5,0,1,0)==1,"schedule overlapping clips");
float pose[9];
check(schedule.apply(rig,1.25,0.5) && rig.exportPosedVertices(0,pose),"sample the overlap");
check(pose[0]==5.25,"verify the result");
<<< "result",pose[0] >>>;
