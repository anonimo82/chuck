// GLX-15.05: ease in and out using smoothstep.
@import "KeyframeIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

KeyframeCurve curve;
check(curve.add(0.0,0.0,"smooth") && curve.add(2.0,100.0,"linear"),"build a two-key transition");
curve.valueAt(0.5)=>float value;
check(Math.fabs(value-15.625)<0.00001,"check the quarter-point value");
<<< "smooth curve at one quarter of the duration",value >>>;
