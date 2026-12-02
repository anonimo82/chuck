// KDN-87.01: export Separate Video Audio.
// Arguments: new.wav.
@import "AudioIO";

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
FileIO existing;
check(!existing.open(me.arg(0),FileIO.READ), "choose a new WAV filename");
check(audio.save(me.arg(0)), "save a separate audio file");
<<< "audio frames", audio.frames() >>>;
