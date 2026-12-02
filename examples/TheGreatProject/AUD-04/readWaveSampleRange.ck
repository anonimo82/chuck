// AUD-04.02: read Wave Sample Range.
@import "../../../tools/multimedia/audio/AudioWaveEdit.ck";
@import "../../../tools/multimedia/audio/AudioWaveSamples.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[0.0,0.25,0.5,0.75]),"create four mono samples");
float data[2];
check(audio.readSamples(1,data),"read a contiguous sample range");
<<< "copied samples",data[0],data[1] >>>;
