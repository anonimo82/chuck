// AUD-63.04: export Audio Ranges.
// Arguments: new output.wav, second new output.wav.
@import "../../../tools/multimedia/audio/AudioWaveFileExport.ck";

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

if(me.args()!=2) fail("Supply 2 file paths as shown in the header");
me.arg(0) => string output;
requireNewFile(output);

AudioBuffer audio;
float signal[4800];
for(0 => int frame; frame < signal.size(); frame++)
    Math.sin(frame*2*pi/100)*0.4 => signal[frame];
if(!audio.importSamples(48000,1,signal)) fail("Could not create the mono tone");

AudioWaveFileExport exporter;
16 => exporter.bits;
me.arg(1) => string nextOutput;
requireNewFile(nextOutput);
if(nextOutput==output || exporter.writeBatch(audio,[0,100],[100,200],[output,nextOutput])!=2)
    fail("Could not export both ranges");
<<< "exported ranges", output, nextOutput >>>;
