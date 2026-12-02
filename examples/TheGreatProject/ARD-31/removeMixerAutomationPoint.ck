// ARD-31.02: remove Mixer Automation Point.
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
check(curve.insert(0,0,"linear") && curve.insert(1,1,"linear") && curve.insert(2,0,"linear") &&
      curve.remove(1) && mixer.at(0).automate(1),"remove the middle peak");
<<< "automation result",mixer.at(0).gain >>>;
