// ARD-14.06: change Media Region Pitch.
@import "../../../tools/multimedia/midi/MediaTimelineRender.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaTimelineSession session;
check(session.create(8000,2,480,120.0),"create session");
AudioBuffer audio;
check(audio.importSamples(8000,1,[0.25,0.5,0.75,1.0,0.25,0.5,0.75,1.0]) &&
      session.addAudio(audio)==0,"add a mono source");
check(session.addTrack(1,0)==0 && session.addRegion(0,0,0,0,8)==0,"place a region");
session.tracks[0].selected() @=> MediaTimelinePlaylist playlist;
check(MediaTimelineRender.transform(session,0,0,0,1.0,1.25),"transform an independent region source");
AudioBuffer result;
check(MediaTimelineRender.audioTrack(session,0,result),"render the transformed region");
<<< "source frames and transformed output",audio.frames(),result.frames(),result.sampleAt(0,0) >>>;
