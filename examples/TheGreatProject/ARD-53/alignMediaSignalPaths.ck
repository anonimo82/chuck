// ARD-53.01: align Media Signal Paths.
@import "../../../tools/multimedia/audio/AudioWaveRecording.ck";
@import "../../../tools/multimedia/audio/AudioPathAlignment.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Impulse pulse;
Delay hardware;
Gain aligned=>blackhole;
3::samp=>hardware.delay;
pulse=>hardware;
AudioPathAlignment alignment;
check(alignment.connect([pulse $ UGen,hardware $ UGen],[aligned $ UGen,aligned $ UGen],[0,3]),
      "align direct and delayed paths");
1.0=>pulse.next;
4::samp=>now;
<<< "combined impulse",aligned.last() >>>;
