// ARD-57.02: stop Media Clip Follow.
@import "../../../tools/multimedia/midi/MediaClipLauncher.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(MediaClipLauncher.follow([1,-1],[1.0,3.0],0.3)==-1,"select the stop action");
<<< "stop action index",-1 >>>;
