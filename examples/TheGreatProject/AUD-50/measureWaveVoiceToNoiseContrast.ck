// AUD-50.02: measure wave voice to noise contrast.
@import "../../../tools/multimedia/audio/AudioWaveAnalysis.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[-0.5,0.5,0.25,0.25]),"create signal and noise reference intervals");
AudioWaveAnalysis.contrast(audio,0,0,2,2,2) => float db;
check(Math.fabs(db-6.0205999)<0.00001,"measure the contrast between the two intervals");
<<< "RMS contrast in dB",db >>>;
