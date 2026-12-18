// AUD-13.01: generate Wave Sine.
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.tone(audio,32,8000,0,1000,0.5),"render the oscillator");
for(0=>int i;i<8;i++) <<< "one period sample",i,audio.sampleAt(i,0) >>>;
