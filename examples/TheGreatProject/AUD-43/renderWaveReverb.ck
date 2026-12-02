// AUD-43.01: render wave reverb.
@import "../../../tools/multimedia/audio/AudioWaveEffects.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[1.0,0.0]),"create an impulse");
check(AudioWaveEffects.reverb(audio,0,1.0,0.25,0.5,800),"render room reflections");
check(audio.frames()==802 && audio.sampleAt(238,0)>0.0,"retain the reverb tail");
<<< "dry impulse and first reflection",audio.sampleAt(0,0),audio.sampleAt(238,0) >>>;
