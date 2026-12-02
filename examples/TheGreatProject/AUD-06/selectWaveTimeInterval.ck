// AUD-06.01: select Wave Time Interval.
@import "../../../tools/multimedia/audio/AudioWaveProject.ck";
@import "../../../tools/multimedia/audio/AudioWaveSamples.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[0.0,0.25,0.5,0.75]),"create four mono samples");
float range[2];
check(audio.readSamples(1,range),"select frames [1,3)");
<<< range[0],range[1] >>>;
