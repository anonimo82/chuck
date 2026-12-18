// ARD-32.02: step Automation Values.
@import "../../../tools/multimedia/midi/MediaAutomationLane.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaAutomationLane lane;
2.0=>lane.origin;
2.0=>lane.rate;
check(lane.write(2,0.25,"step") && lane.write(3,1,"step"),"write step keys");
<<< "held value and next value", lane.read(2.5),lane.read(3) >>>;
