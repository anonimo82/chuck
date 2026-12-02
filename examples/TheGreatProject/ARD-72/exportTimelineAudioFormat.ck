// ARD-72.01: export Timeline Audio Format.
// Arguments: new.flac.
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
check(setting.write(audio,0,audio.frames(),me.arg(0)) && decoded.load(me.arg(0)), "round-trip FLAC");
<<< "FLAC decoded frames", decoded.frames() >>>;
