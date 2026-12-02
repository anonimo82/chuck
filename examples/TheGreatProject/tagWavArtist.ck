// AUD-62.02: tag Wav Artist.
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

if(!audio.saveTaggedWav(output,"","Example Ensemble","","","","",[0])) fail("Could not save tag");
<<< "artist", AudioIO.fileTag(output,1) >>>;
