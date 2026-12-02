// ARD-01.01: create Media Timeline Session.
@import "../../../tools/multimedia/midi/MediaTimelineSession.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaTimelineSession session;
check(session.create(8000,2,480,120.0),"create session");
<<< "empty audio and MIDI source counts",session.audio.size(),session.sequences.size() >>>;
