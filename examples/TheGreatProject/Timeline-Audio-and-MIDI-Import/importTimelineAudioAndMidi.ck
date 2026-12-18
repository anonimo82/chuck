// ARD-74.01: import Timeline Audio And Midi.
// Arguments: input.wav:input.mid.
@import "../../../tools/multimedia/midi/MediaTimelineExchange.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==2, "Supply the arguments listed in the header");

MediaTimelineSession timeline;
check(timeline.create(8000,1,480,120.0), "create session");
check(MediaTimelineExchange.importAudio(timeline,me.arg(0),1)==0 &&
      MediaTimelineExchange.importMidi(timeline,me.arg(1))==0, "import reusable audio and MIDI assets");
<<< "audio frames", timeline.audio[0].frames(), "first MIDI track notes", timeline.sequences[0].notes(0) >>>;
