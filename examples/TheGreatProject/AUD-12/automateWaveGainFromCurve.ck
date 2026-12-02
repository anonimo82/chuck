// AUD-12.04: automate Wave Gain From Curve.
@import "../../../tools/multimedia/audio/AudioWaveMix.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
KeyframeCurve automation;
check(audio.importSamples(8000,1,[0.25,0.5,0.75]) && automation.add(0,1,"step") &&
      automation.add(2.0/8000,0,"step") && AudioWaveMix.envelope(audio,automation),"automate gain down to zero");
<<< audio.sampleAt(0,0),audio.sampleAt(1,0),audio.sampleAt(2,0) >>>;
