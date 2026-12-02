// AUD-12.03: interpolate Wave Envelope.
@import "../../../tools/multimedia/audio/AudioWaveMix.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

KeyframeCurve envelope;
check(envelope.add(0,0,"linear") && envelope.add(1.0/8000,1,"linear"),"build an amplitude curve");
<<< "value halfway between keys",envelope.valueAt(0.5/8000) >>>;
