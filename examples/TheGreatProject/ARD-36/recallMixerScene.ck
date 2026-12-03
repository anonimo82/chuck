// ARD-36.02: recall Mixer Scene.
@import "../../../tools/multimedia/midi/MediaAutomationLane.ck";
@import "../../../tools/multimedia/midi/MediaTimelineMixer.ck";
@import "../../../tools/multimedia/midi/MediaMixerScene.ck";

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
0.25=>strip.gain;
MediaMixerScene scene;
check(scene.capture(mixer),"capture settings in memory");
1.0=>strip.gain;
1=>strip.muted;
check(scene.recall(mixer),"restore the captured strip state");
<<< "restored gain and mute",strip.gain,strip.muted >>>;
