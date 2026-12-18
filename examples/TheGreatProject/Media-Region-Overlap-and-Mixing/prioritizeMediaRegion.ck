// ARD-13.03: prioritize Media Region.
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
check(session.addRegion(0,0,0,0,4)==1,"overlap a second region on the same track");
AudioBuffer result;
1=>playlist.at(1).priority;
1.0=>playlist.at(1).opacity;
0.5=>playlist.at(1).gain;
check(MediaTimelineRender.audioTrack(session,0,result),"render the track");
<<< "first two samples",result.sampleAt(0,0),result.sampleAt(1,0) >>>;
