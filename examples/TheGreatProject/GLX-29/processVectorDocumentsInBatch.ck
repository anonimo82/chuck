// GLX-29.02: apply a resizing operation to several independent documents.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");

VectorImage documents[3];
for(0=>int i;i<documents.size();i++) {
    check(documents[i].create(16,16) && documents[i].addRect(1,1,4+i,4,0xff0000,1.0),"prepare the next document");
    check(documents[i].resizeContent(32,32) && documents[i].width()==32,"resize that document");
    <<< "document index and resized width",i,documents[i].width() >>>;
}
