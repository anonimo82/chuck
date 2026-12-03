// KDN-87.04: export Combined Video Audio.
// Arguments: new.mkv.
@import "../../../tools/multimedia/video/VideoTimelineExport.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1, "Supply the arguments listed in the header");

VideoTimeline timeline;
RasterImage image;
check(image.create(16,16) && image.fill(255,0,0,128) &&
      timeline.create(16,16,4,1,1,1,0) && timeline.addTrack()==0 &&
      timeline.still(image,4)==0 && timeline.place(0,0,0,0,4)==0, "build a four-frame timeline");
AudioBuffer audio;
float pcm[8000];
for(0 => int frame; frame < pcm.size(); frame++)
    Math.sin(frame*2*pi/100)*0.25 => pcm[frame];
check(audio.importSamples(8000,1,pcm), "create mono PCM");
VideoAudio decoded;
check(VideoTimelineExport.movie(timeline,0,4,audio,me.arg(0)) && decoded.load(me.arg(0),0), "write and read multiplexed PCM");
<<< "decoded audio frames", decoded.frames() >>>;
