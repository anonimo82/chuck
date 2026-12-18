// AUD-12.01: apply Wave Amplitude Envelope.
@import "../../../tools/multimedia/audio/AudioWaveMix.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

KeyframeCurve envelope;
check(envelope.add(0,0,"linear") && envelope.add(1.0/8000,1,"linear"),"build an amplitude curve");
AudioBuffer audio;
check(audio.importSamples(8000,1,[0.25,0.5]) && AudioWaveMix.envelope(audio,envelope),"apply amplitude envelope");
<<< audio.sampleAt(0,0),audio.sampleAt(1,0) >>>;
