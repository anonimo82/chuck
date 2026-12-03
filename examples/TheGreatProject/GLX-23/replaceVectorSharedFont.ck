// GLX-23.09: change the font for text objects using the same family.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");

check(image.addText("A","Sans",10,400,0,1,1,0xff0000,1) &&
      image.addText("B","Sans",10,400,0,15,1,0x0000ff,1),"create two text objects");
check(image.replaceSharedFont("Sans","Serif")==2 &&
      image.textFont(0)=="Serif" && image.textFont(1)=="Serif","regenerate both outlines");
<<< "font families after replacement",image.textFont(0),image.textFont(1) >>>;
