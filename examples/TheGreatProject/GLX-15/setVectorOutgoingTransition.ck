// GLX-15.08: set an outgoing temporal handle on the source key.
@import "KeyframeIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

KeyframeCurve curve;
check(curve.add(0.0,0.0,"linear") && curve.add(2.0,100.0,"linear"),"build a two-key transition");
curve.valueAt(1.0)=>float linearValue;
check(curve.setHandle(0,1,0.25,0.8),"assign the temporal control handle");
curve.valueAt(1.0)=>float eased;
check(eased>linearValue,"compare with the original linear transition");
<<< "linear and eased values at one second",linearValue,eased >>>;
