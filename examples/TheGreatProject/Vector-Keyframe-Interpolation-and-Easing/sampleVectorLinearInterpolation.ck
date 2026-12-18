// GLX-15.01: sample a constant rate of change.
@import "KeyframeIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

KeyframeCurve curve;
check(curve.add(0.0,0.0,"linear") && curve.add(2.0,100.0,"linear"),"build a two-key transition");
curve.valueAt(0.5)=>float value;
check(Math.fabs(value-25.000)<0.00001,"check the quarter-point value");
<<< "linear curve at one quarter of the duration",value >>>;
