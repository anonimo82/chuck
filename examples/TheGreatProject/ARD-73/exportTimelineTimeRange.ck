// ARD-73.01: export Timeline Time Range.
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
AudioBuffer decoded;
check(setting.write(audio,2000,4000,me.arg(0)) && decoded.load(me.arg(0)), "export a selected sample interval");
<<< "exported frames", decoded.frames() >>>;
