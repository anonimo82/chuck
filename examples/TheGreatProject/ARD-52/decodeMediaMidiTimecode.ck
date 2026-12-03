// ARD-52.02: decode Media Midi Timecode.
@import "../../../tools/multimedia/midi/MediaTimecode.ck";
@import "../../../tools/multimedia/midi/MediaClipLauncher.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaTimecode decoder;
@(12,34,56,20)=>vec4 stamp;
MediaTimecode.quarterFrames(stamp,1) @=> int words[];
for(auto word : words) decoder.quarterFrame(word);
check(decoder.label==stamp,"decode eight quarter frames");
<<< "decoded label",decoder.label >>>;
