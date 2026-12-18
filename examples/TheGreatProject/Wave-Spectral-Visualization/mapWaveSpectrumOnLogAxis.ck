// AUD-52.04: map wave spectrum on log axis.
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
AudioWaveSpectral.map(audio,0,256,2,1,4,512.0) @=> float bins[];
check(bins.size()==4 && bins[0]>0.49,"locate the tone at the logarithmic floor");
for(0=>int row;row<bins.size();row++)
    <<< "Hz and magnitude",512.0*Math.pow(8.0,row/3.0),bins[row] >>>;
