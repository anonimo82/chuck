// AUD-62.07: write Wav Cue Frames.
// Arguments: new output.wav.
@import "AudioIO";

fun void fail(string message) {
    <<< "ERROR", message >>>;
    me.exit();
}

fun void requireNewFile(string path) {
    FileIO existing;
    if(existing.open(path,FileIO.READ)) {
        existing.close();
        fail("Choose a new output file: " + path);
    }
}

if(me.args()!=1) fail("Supply 1 file path as shown in the header");
me.arg(0) => string output;
requireNewFile(output);

AudioBuffer audio;
float signal[4800];
for(0 => int frame; frame < signal.size(); frame++)
    Math.sin(frame*2*pi/100)*0.4 => signal[frame];
if(!audio.importSamples(48000,1,signal)) fail("Could not create the mono tone");

int frames[2];
if(!audio.saveTaggedWav(output,"","","","","","",[17,200]) ||
    AudioIO.readCueFrames(output,frames)!=2) fail("Could not round-trip the cue frames");
<<< "cue frames", frames[0], frames[1] >>>;
