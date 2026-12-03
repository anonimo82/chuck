// AUD-35.01: transpose Wave At Fixed Duration.
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.tone(audio,8000,8000,0,200,0.5),"generate a test tone");
check(audio.timePitch(1.0,1.0,1.5,1.5),"process the source buffer");
int periods;
for(801=>int i;i<4000;i++)
    if(audio.sampleAt(i-1,0)<=0 && audio.sampleAt(i,0)>0) periods++;
<<< "frames and approximate Hz",audio.frames(),periods*8000.0/3199 >>>;
