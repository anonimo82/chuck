// GLX-14.01: insert an intermediate scalar key.
@import "KeyframeIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

KeyframeCurve curve;
check(curve.add(0.0,0.0,"linear") && curve.add(2.0,20.0,"linear"),"create two automation keys");
check(curve.insert(1.0,4.0,"linear") && curve.keyTime(1)==1.0,"insert the key in chronological order");
<<< "inserted key value",curve.keyValue(1) >>>;
