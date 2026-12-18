// GLX-01.08: read a document title and description.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(64,48),"create a 64 by 48 canvas");
check(image.setMetadata("Orbit","A study in moving circles"),"supply metadata");
check(image.title()=="Orbit" && image.description()=="A study in moving circles","retrieve both values");
<<< "metadata",image.title(),image.description() >>>;
