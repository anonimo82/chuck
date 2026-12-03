// ARD-31.04: reorder Mixer Automation Points.
@import "../../../tools/multimedia/midi/MediaTimelineMixer.ck";
@import "../../../tools/multimedia/midi/MediaMixerGroup.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaTimelineMixer mixer;
check(mixer.add(0)==0,"add a track");
mixer.at(0).automation @=> KeyframeCurve curve;
check(curve.insert(1,0,"linear") && curve.insert(2,1,"linear") && curve.moveKey(1,0),
      "move the later key before the first");
<<< "automation result",curve.keyTime(0),curve.keyTime(1) >>>;
