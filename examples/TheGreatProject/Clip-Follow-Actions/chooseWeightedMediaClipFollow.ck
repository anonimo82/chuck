// ARD-57.04: choose Weighted Media Clip Follow.
@import "../../../tools/multimedia/midi/MediaClipLauncher.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

<<< "choices for two explicit draws",MediaClipLauncher.follow([1,-1],[1.0,3.0],0.2),
    MediaClipLauncher.follow([1,-1],[1.0,3.0],0.3) >>>;
