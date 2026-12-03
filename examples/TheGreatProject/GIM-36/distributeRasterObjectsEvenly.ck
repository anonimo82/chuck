// GIM-36.11: distribute four raster positions evenly between reference coordinates.
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

for(0=>int i;i<4;i++) {
    MediaGeometry.distribute(10,40,i/3.0)=>float position;
    check(position==10+10*i,"verify the equal step");
    <<< "item and position",i,position >>>;
}
