// AUD-39.02: repeat Wave Buffer.
@import "../../../tools/multimedia/audio/AudioWaveTime.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[1.0,0.5,0.25,0.125]),"prepare PCM");
check(AudioWaveTime.repeatBuffer(audio,3),"process the source buffer");
<<< "three copies total frames",audio.frames() >>>;
