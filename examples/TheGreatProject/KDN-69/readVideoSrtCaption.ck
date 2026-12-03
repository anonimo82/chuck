// KDN-69.01: read Video Srt Caption.
// Arguments: input.srt.
@import "SubtitleIO";
@import "VideoIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1,"supply a .srt subtitle file");
check(SubtitleIO.count(me.arg(0))>0,"read a text cue from the supplied format");
<<< "start time and first cue",SubtitleIO.startTime(me.arg(0),0),SubtitleIO.text(me.arg(0),0) >>>;
