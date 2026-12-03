// ARD-34.04: automate Mixer Send.
@import "../../../tools/multimedia/midi/MediaAutomationLane.ck";
@import "../../../tools/multimedia/midi/MediaTimelineMixer.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaAutomationLane lane;
2.0=>lane.origin;
2.0=>lane.rate;
MediaTimelineMixer mixer;
check(mixer.add(0)==0 && mixer.add(1)==1 && mixer.connect(0,0,1,0,1,1.0)==0,"configure mixer and send");
mixer.at(0) @=> MediaMixerStrip strip;
mixer.routes[0] @=> MediaMixerRoute route;
check(lane.write(2,0.25,"step") && lane.apply(2,route),"apply send level");
<<< route.send.gain() >>>;
