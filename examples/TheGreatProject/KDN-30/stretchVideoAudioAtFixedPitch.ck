// KDN-30.01: stretch Video Audio At Fixed Pitch.
@import "../../../tools/multimedia/video/VideoTimelineRetime.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer tone, stretched;
float sine[4800];
for(0=>int index; index<sine.size(); index++) Math.sin(2*pi*440*index/48000)*0.4 => sine[index];
check(tone.importSamples(48000,1,sine) && VideoTimelineRetime.stretchAudio(tone,0.75,stretched),
      "stretch an A4 tone");
int pitches[1];
check(stretched.detectPitches(0,stretched.frames(),0.01,0.65,pitches),"inspect pitch after stretch");
<<< "original frames, stretched frames, MIDI pitch",tone.frames(),stretched.frames(),pitches[0] >>>;
