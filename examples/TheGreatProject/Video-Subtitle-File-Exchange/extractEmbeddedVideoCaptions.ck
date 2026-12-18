// KDN-69.04: extract Embedded Video Captions.
// Arguments: input.mkv:new.vtt.
@import "SubtitleIO";
@import "VideoIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==2,"supply an MKV with a SubRip track and a new VTT path");
check(VideoIO.extractTextSubtitles(me.arg(0),0,me.arg(1)),"extract text subtitle stream zero");
<<< "first extracted cue",SubtitleIO.text(me.arg(1),0) >>>;
