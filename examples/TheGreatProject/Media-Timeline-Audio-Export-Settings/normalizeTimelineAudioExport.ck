// ARD-72.03: normalize Timeline Audio Export.
// Arguments: new.wav.
@import "../../../tools/multimedia/midi/MediaTimelineExchange.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1, "Supply the arguments listed in the header");

AudioBuffer audio;
float pcm[8000];
for(0 => int frame; frame < pcm.size(); frame++)
    Math.sin(frame*2*pi/100)*0.25 => pcm[frame];
check(audio.importSamples(8000,1,pcm), "create mono PCM");
AudioWaveFileExport setting;
24 => setting.bits;
0 => setting.normalization;
-6.0 => setting.targetDb;
AudioBuffer decoded;
check(setting.write(audio,0,audio.frames(),me.arg(0)) && decoded.load(me.arg(0)), "export with peak normalization");
<<< "source and exported peak", audio.peak(), decoded.peak() >>>;
