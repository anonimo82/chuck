// GIM-36.12: drive distribution by a nonlinear progress parameter.
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

for(0=>int i;i<3;i++) {
    i/2.0=>float fraction;
    MediaGeometry.distribute(10,50,fraction*fraction)=>float position;
    check(position==10+10*i*i,"observe the quadratically spaced positions");
    <<< "item and parameterized position",i,position >>>;
}
