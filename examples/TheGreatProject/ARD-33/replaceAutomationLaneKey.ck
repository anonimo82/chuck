// ARD-33.03: replace Automation Lane Key.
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
check(lane.write(2.5,0.4,"linear") && lane.write(2.5,0.8,"step"),"replace the value at the same time");
<<< lane.curve.count(),lane.read(2.5) >>>;
