// GLX-14.03: duplicate a key at a different time.
@import "KeyframeIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

KeyframeCurve curve;
check(curve.add(0.0,0.0,"linear") && curve.add(2.0,20.0,"linear"),"create two automation keys");
check(curve.duplicateKey(1,3.0) && curve.keyValue(2)==20.0,"copy the final value to a new time");
<<< "duplicated key time and value",curve.keyTime(2),curve.keyValue(2) >>>;
