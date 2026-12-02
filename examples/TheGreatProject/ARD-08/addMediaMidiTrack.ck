// ARD-08.02: add Media Midi Track.
@import "../../../tools/multimedia/midi/MediaTimelineSession.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaTimelineSession session;
check(session.create(8000,2,480,120.0),"create session");
check(session.addTrack(0,1)==0,"add configured track");
<<< "track width and MIDI flag",session.tracks[0].channels,session.tracks[0].midi >>>;
