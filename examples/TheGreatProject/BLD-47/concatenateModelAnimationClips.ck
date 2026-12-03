// BLD-47.04: append a second animation clip after the first.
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
check(schedule.append(0,1,0,1,0)==0 &&
      schedule.append(1,1,0,1,0)==1,"lay clips end-to-end");
float pose[9];
check(schedule.apply(rig,1.25,0.5) && rig.exportPosedVertices(0,pose),"sample the appended hold clip");
check(pose[0]==10 && schedule.timeline.duration()==2,"verify the result");
<<< "result",schedule.timeline.duration(),pose[0] >>>;
