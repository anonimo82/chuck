// KDN-91.02: interpolate Video Effect Parameter.
@import "KeyframeIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

KeyframeCurve opacity;
check(opacity.add(0,0,"linear") && opacity.add(2,1,"linear"),"set effect opacity keyframes");
<<< "opacity at 0.5 and 1.5 seconds",opacity.valueAt(0.5),opacity.valueAt(1.5) >>>;
