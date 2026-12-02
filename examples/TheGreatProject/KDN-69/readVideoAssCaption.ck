// KDN-69.02: read Video Ass Caption.
// Arguments: input.ass.
@import "SubtitleIO";
@import "VideoIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1,"supply a .ass subtitle file");
check(SubtitleIO.count(me.arg(0))>0,"read a text cue from the supplied format");
<<< "start time and first cue",SubtitleIO.startTime(me.arg(0),0),SubtitleIO.text(me.arg(0),0) >>>;
