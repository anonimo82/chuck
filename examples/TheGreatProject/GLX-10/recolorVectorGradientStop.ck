// GLX-10.08: change a stop color.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addRect(0,0,32,32,0xc05030,1.0),"create a rectangle");
[0.0,0.0,1.0,0.0] @=> float axis[];
[0.0,16711680.0,1.0,1.0,255.0,1.0] @=> float stops[];
check(image.setGradient(0,0,0,axis,stops),"apply a linear red-to-blue fill");
check(image.setGradientStop(0,0,1,1.0,0x00ff00,1.0),"replace the blue endpoint with green");
float updated[6];
check(image.getGradientData(0,0,1,updated) && updated[4]==0x00ff00,"read the replacement RGB value");
<<< "packed endpoint color",updated[4] $ int >>>;
