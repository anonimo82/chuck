// AUD-61.05: transcode Adts Aac.
// Arguments: new output.aac, existing input.wav.
@import "VideoIO";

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

me.arg(1) => string input;
VideoAudio decoded;
if(!VideoIO.transcodeAudioFile(input,output,0,96) || !decoded.load(output,0))
    fail("Could not transcode and decode " + output);
<<< "decoded frames", decoded.frames(), "channels", decoded.channels() >>>;
