// KDN-08.01: add Video Timeline Track.
@import "../../../tools/multimedia/video/VideoTimeline.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VideoTimeline timeline;
check(timeline.create(16,8,24,1,1,1,0),"create video timeline");
check(timeline.addTrack()==0 && timeline.addTrack()==1,"create two tracks");
<<< "track count",timeline.tracks.size() >>>;
