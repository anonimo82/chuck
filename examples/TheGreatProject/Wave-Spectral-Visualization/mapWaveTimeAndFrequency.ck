// AUD-52.01: map wave time and frequency.
@import "../../../tools/multimedia/audio/AudioWaveSpectral.ck";
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.tone(audio,2048,8192,0,512,0.5),"generate a test tone");
AudioWaveSpectral.map(audio,0,256,2,4,129,0.0) @=> float grid[];
check(grid.size()==4*129,"build four time columns");
<<< "512 Hz magnitude in successive columns",grid[16],grid[129+16] >>>;
