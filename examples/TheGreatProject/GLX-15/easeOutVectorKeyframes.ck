// GLX-15.04: decelerate toward the final key.
@import "KeyframeIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

KeyframeCurve curve;
check(curve.add(0.0,0.0,"easeOut") && curve.add(2.0,100.0,"linear"),"build a two-key transition");
curve.valueAt(0.5)=>float value;
check(Math.fabs(value-43.750)<0.00001,"check the quarter-point value");
<<< "easeOut curve at one quarter of the duration",value >>>;
