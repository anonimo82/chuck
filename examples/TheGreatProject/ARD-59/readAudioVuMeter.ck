// ARD-59.04: read Audio Vu Meter.
@import "../../../tools/multimedia/audio/AudioWaveMeter.ck";
@import "../../../tools/multimedia/audio/AudioWaveLevels.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioWaveMeter meter;
check(meter.update(1.0,0.01,0.5) && meter.update(0.1,0.1,0.5),"sample a loud signal then a quiet signal");
<<< "smoothed VU response",meter.vu >>>;
