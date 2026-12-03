// KDN-95.02: generate Video Render Jobs.
// Arguments: new-output-prefix.
@import "../../../tools/multimedia/video/VideoTimelineBatch.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1,"supply the paths listed in the header");

VideoTimeline timeline;
RasterImage image;
check(image.create(8,8) && image.fill(160,20,20,255) &&
      timeline.create(8,8,4,1,1,1,0) && timeline.addTrack()==0 &&
      timeline.still(image,4)==0 && timeline.place(0,0,0,0,4)==0,"build a four-frame sequence");
int starts[0], counts[0];
string files[0];
for(0=>int index;index<2;index++) {
    starts << index*2;
    counts << 2;
    files << me.arg(0)+Std.itoa(index)+".mkv";
}
check(VideoTimelineBatch.movies(timeline,starts,counts,null,files)==2,"render programmatically generated jobs");
<<< "generated starts",starts[0],starts[1] >>>;
