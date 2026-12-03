// ARD-15.01: group Media Regions.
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
check(playlist.split(0,4),"make two adjacent regions");
check(playlist.groupRegions([0,1],7) && playlist.moveGroup(7,3),"move the grouped regions together");
<<< "grouped starts",playlist.at(0).start,playlist.at(1).start >>>;
