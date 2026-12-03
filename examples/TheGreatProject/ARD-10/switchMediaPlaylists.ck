// ARD-10.03: switch Media Playlists.
@import "../../../tools/multimedia/midi/MediaTimelineSession.ck";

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
check(session.tracks[0].clonePlaylist()==1 && session.tracks[0].select(1),"create and select an alternate playlist");
check(session.tracks[0].selected().remove(0) && session.tracks[0].select(0),"return to the original playlist");
<<< "active playlist and region count",session.tracks[0].active,session.tracks[0].selected().regions.size() >>>;
