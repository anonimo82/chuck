// ARD-32.01: interpolate Automation Continuously.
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
check(lane.write(2.0,0.0,"linear") && lane.write(3.0,1.0,"linear"),"insert endpoint keys");
<<< "linear midpoint",lane.read(2.5) >>>;
