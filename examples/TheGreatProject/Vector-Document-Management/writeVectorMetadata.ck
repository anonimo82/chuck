// GLX-01.09: write title and description to editable SVG.
// Arguments: unused output SVG path.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(64,48),"create a 64 by 48 canvas");
check(me.args()==1,"supply an unused SVG path");
check(image.setMetadata("Orbit","A study in moving circles"),"set document metadata");
check(image.save(me.arg(0)),"save an editable SVG");
VectorImage reopened;
check(reopened.loadEditable(me.arg(0)) && reopened.title()=="Orbit" &&
    reopened.description()=="A study in moving circles","recover the saved metadata");
<<< "title saved in SVG",reopened.title() >>>;
