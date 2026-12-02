// AUD-12.02: add Wave Envelope Control Points.
@import "../../../tools/multimedia/audio/AudioWaveMix.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

KeyframeCurve envelope;
check(envelope.add(0,0,"linear") && envelope.add(1,1,"linear") && envelope.add(2,0,"linear"),"add three control points");
<<< "number of keys and midpoint time",envelope.count(),envelope.keyTime(1) >>>;
