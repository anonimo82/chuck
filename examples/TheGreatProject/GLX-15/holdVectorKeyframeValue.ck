// GLX-15.02: hold a value until the next key.
@import "KeyframeIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

KeyframeCurve curve;
check(curve.add(0.0,0.0,"step") && curve.add(2.0,100.0,"linear"),"build a two-key transition");
curve.valueAt(0.5)=>float value;
check(Math.fabs(value-0.000)<0.00001,"check the quarter-point value");
<<< "step curve at one quarter of the duration",value >>>;
