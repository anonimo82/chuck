// GLX-14.02: delete a key from the curve.
@import "KeyframeIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

KeyframeCurve curve;
check(curve.add(0.0,0.0,"linear") && curve.add(2.0,20.0,"linear"),"create two automation keys");
check(curve.insert(1.0,4.0,"linear") && curve.remove(1) && curve.count()==2,"remove the intermediate key");
<<< "midpoint after removal",curve.valueAt(1.0) >>>;
