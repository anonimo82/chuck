// KDN-74.02: generate Seeded Video Noise.
@import "../../../tools/multimedia/video/VideoCaptionCue.ck";
@import "../../../tools/multimedia/video/VideoTimelineSync.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage noise, repeatFrame;
check(VideoFrameGraphics.noise(noise,8,8,42) && VideoFrameGraphics.noise(repeatFrame,8,8,42),"generate seeded video noise");
<<< "same sample with identical seeds",noise.pixelAt(3,3,0),repeatFrame.pixelAt(3,3,0) >>>;
