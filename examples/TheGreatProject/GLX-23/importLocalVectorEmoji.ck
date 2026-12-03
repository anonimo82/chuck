// GLX-23.12: place a local editable vector face icon.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");

check(image.importVectorEmoji(me.dir()+"../data/vector-face.svg",4,4,24,24),"import and place the icon");
check(image.nodeType([0])=="g" && image.nodeChildren([0])==4,"preserve the four vector shapes");
<<< "imported vector icon children",image.nodeChildren([0]) >>>;
