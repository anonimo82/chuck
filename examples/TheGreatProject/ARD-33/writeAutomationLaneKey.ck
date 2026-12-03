// ARD-33.02: write Automation Lane Key.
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
check(lane.write(2.5,0.4,"linear"),"write a key at session time 2.5");
<<< lane.curve.keyTime(0),lane.read(2.5) >>>;
