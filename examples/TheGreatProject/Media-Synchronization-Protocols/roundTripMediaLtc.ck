// ARD-52.03: round Trip Media Ltc.
@import "../../../tools/multimedia/midi/MediaTimecode.ck";
@import "../../../tools/multimedia/midi/MediaClipLauncher.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaTimecode decoder;
AudioBuffer ltc;
@(12,34,56,20)=>vec4 stamp;
check(MediaTimecode.encodeLtc(stamp,1,48000,ltc) && decoder.decodeLtc(ltc,1) &&
      decoder.label==stamp,"encode and decode 25 fps timecode in PCM");
<<< "decoded label and PCM frames",decoder.label,ltc.frames() >>>;
