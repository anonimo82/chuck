// ARD-07.04: check Transferred Media Asset.
// Arguments: source.wav:transferred/source.wav.
// python tools/multimedia/midi/media_assets.py pack assets.zip source.wav
// python tools/multimedia/midi/media_assets.py restore assets.zip transferred
@import "../../../tools/multimedia/audio/AudioWaveMeter.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==2,"supply the paths listed in the header");
AudioBuffer original, transferred;
check(original.load(me.arg(0)) && transferred.load(me.arg(1)),"open original and transferred WAV");
check(AudioWaveMeter.compare(original,transferred)==@(0,0,1),"verify identical transferred samples");
<<< "transferred frames",transferred.frames() >>>;
