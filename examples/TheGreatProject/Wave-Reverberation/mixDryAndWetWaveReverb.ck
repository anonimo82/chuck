// AUD-43.05: mix dry and wet wave reverb.
@import "../../../tools/multimedia/audio/AudioWaveEffects.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[1.0,0.0]),"create an impulse");
0.75 => float wet;
check(AudioWaveEffects.reverb(audio,0,1.0,0.25,wet,800),"blend dry and wet audio");
check(audio.sampleAt(0,0)==1.0-wet,"retain the requested dry signal");
<<< "dry impulse and wet reflection",audio.sampleAt(0,0),audio.sampleAt(238,0) >>>;
