// GLX-14.04: move a key without changing its value.
@import "KeyframeIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

KeyframeCurve curve;
check(curve.add(0.0,0.0,"linear") && curve.add(2.0,20.0,"linear"),"create two automation keys");
check(curve.moveKey(1,4.0) && curve.keyTime(1)==4.0,"move the key from two to four seconds");
<<< "new time and retained value",curve.keyTime(1),curve.keyValue(1) >>>;
