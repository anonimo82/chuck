// AUD-38.02: ramp Wave Pitch.
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.tone(audio,8000,8000,0,200,0.5),"generate a test tone");
check(audio.timePitch(1.0,1.0,0.75,1.5),"process the source buffer");
int early,late;
for(401=>int i;i<2400;i++) if(audio.sampleAt(i-1,0)<=0 && audio.sampleAt(i,0)>0) early++;
for(4401=>int i;i<6400;i++) if(audio.sampleAt(i-1,0)<=0 && audio.sampleAt(i,0)>0) late++;
<<< "early and late crossing counts",early,late >>>;
