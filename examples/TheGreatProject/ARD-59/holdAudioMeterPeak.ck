// ARD-59.03: hold Audio Meter Peak.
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
<<< "retained peak",meter.peakHold >>>;
check(meter.update(0.1,0.41,0.5),"advance past the hold time");
<<< "new peak after expiry",meter.peakHold >>>;
