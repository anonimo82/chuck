// ARD-02.02: configure Media Session Channels.
@import "../../../tools/multimedia/midi/MediaTimelineSession.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaTimelineSession session;
check(session.create(8000,2,480,120.0),"create session");
<<< "output channels",session.outputChannels >>>;
