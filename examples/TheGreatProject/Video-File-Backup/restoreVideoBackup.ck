// KDN-94.04: restore Video Backup.
// Arguments: backup.mkv:new-restored.mkv.
@import "MediaAnalysis";
@import "VideoIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==2,"supply the paths listed in the header");

check(MediaFileState.restore(me.arg(0),me.arg(1),0),"restore the backup to a new path");
VideoClip clip;
check(clip.load(me.arg(1)),"decode the restored video");
<<< "restored video width",VideoIO.width(me.arg(1)) >>>;
