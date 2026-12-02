// KDN-94.03: backup Video File.
// Arguments: input.mkv:new-backup.mkv.
@import "MediaAnalysis";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==2,"supply the paths listed in the header");

check(MediaFileState.backup(me.arg(0),me.arg(1),0),"make an exclusive backup");
<<< "backup path",me.arg(1) >>>;
