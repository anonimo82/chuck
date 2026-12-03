// KDN-03.01: import Video Timeline Clip.
// Arguments: input.mkv.
@import "../../../tools/multimedia/video/VideoTimeline.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VideoTimeline timeline;
check(timeline.create(16,8,24,1,1,1,0),"create video timeline");
check(me.args()==1 && timeline.video(me.arg(0),0,2)==0,"decode the first two source frames");
<<< "decoded frames",timeline.sources[0].frames.size() >>>;
