// KDN-69.05: convert Video Captions With Loss Report.
// Arguments: input.srt:new.ass.
@import "SubtitleIO";
@import "VideoIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==2,"supply SRT input and a new ASS path");
SubtitleIO.convertWithLoss(me.arg(0),me.arg(1))=>int status;
check(status>0,"convert the subtitle file");
<<< "conversion status and first start time",status,SubtitleIO.startTime(me.arg(1),0) >>>;
