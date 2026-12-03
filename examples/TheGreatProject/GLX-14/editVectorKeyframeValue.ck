// GLX-14.05: change the value at a fixed key time.
@import "KeyframeIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

KeyframeCurve curve;
check(curve.add(0.0,0.0,"linear") && curve.add(2.0,20.0,"linear"),"create two automation keys");
check(curve.set(1,2.0,32.0,"linear") && curve.keyValue(1)==32.0,"edit the final key value");
<<< "midpoint after the value edit",curve.valueAt(1.0) >>>;
