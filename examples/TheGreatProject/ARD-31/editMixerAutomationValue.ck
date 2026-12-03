// ARD-31.03: edit Mixer Automation Value.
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
check(curve.insert(0,0,"linear") && curve.insert(2,0.5,"linear") &&
      curve.set(1,2,1,"linear") && mixer.at(0).automate(1),"raise the second point");
<<< "automation result",mixer.at(0).gain >>>;
