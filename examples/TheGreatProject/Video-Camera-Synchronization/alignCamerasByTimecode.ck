// KDN-23.02: align Cameras By Timecode.
// Arguments: reference.mkv:camera.mkv.
@import "../../../tools/multimedia/video/VideoTimelineSync.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VideoClip reference, camera;
int delta[1];
check(me.args()==2 && reference.load(me.arg(0)) && camera.load(me.arg(1)),"load two tagged clips");
check(VideoTimelineSync.fileOffset(reference,camera,0,delta),"compare 24-fps timecodes");
<<< "timecode difference in frames",delta[0] >>>;
