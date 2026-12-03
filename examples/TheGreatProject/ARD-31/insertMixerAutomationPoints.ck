// ARD-31.01: insert Mixer Automation Points.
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
check(curve.insert(0,0,"linear") && curve.insert(2,1,"linear") &&
      mixer.at(0).automate(1),"sample between two inserted points");
<<< "automation result",mixer.at(0).gain >>>;
