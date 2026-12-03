// KDN-87.03: export Subtitle Sidecar.
// Arguments: new.vtt.
@import "SubtitleIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1, "Supply the arguments listed in the header");

SubtitleTrack captions;
FileIO existing;
check(!existing.open(me.arg(0),FileIO.READ), "choose a new VTT filename");
check(captions.add(0,500,"A caption") && captions.save(me.arg(0)), "write sidecar subtitle");
<<< "round-trip text", SubtitleIO.text(me.arg(0),0) >>>;
