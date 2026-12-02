@import "RasterIO";

fun void verify(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

RasterImage red, blue, output;
RasterSequence pages, restored, animation;
verify(red.create(4,4) && red.fill(255,0,0,128) && blue.create(2,3) &&
       blue.fill(0,0,255,255) && pages.append(red,0) && pages.append(blue,0) &&
       red.fill(255,0,0,255) && pages.page(0,output) && output.pixelAt(0,0,3)==128,
       "append independent page pixels");
verify(pages.save("plain.tiff",0) && pages.save("zip.tiff",1) &&
       !pages.save("zip.tiff",1) && restored.load("zip.tiff") &&
       restored.count()==2 && restored.page(0,output) && output.width()==4 &&
       output.pixelAt(0,0,3)==128 && restored.page(1,output) &&
       output.width()==2 && output.height()==3 && output.pixelAt(0,0,2)==255,
       "multipage TIFF RGBA ZIP and exclusive output");
verify(!restored.load("missing.tiff") && restored.count()==2 &&
       !restored.page(2,output) && output.width()==2 &&
       !pages.save("wrong.gif",0),"invalid inputs preserve state");
verify(blue.resize(4,4) && animation.append(red,80) && animation.append(blue,130) &&
       animation.save("animated.gif",0) && restored.load("animated.gif") &&
       restored.count()==2 && restored.delayMs(0)==80 && restored.delayMs(1)==130 &&
       restored.page(0,output) && output.pixelAt(0,0,0)==255 &&
       restored.page(1,output) && output.pixelAt(0,0,2)==255,"GIF frame order and timing");
animation.clear();
verify(animation.count()==0 && animation.delayMs(0)==-1 && animation.append(red,13) &&
       !animation.save("invalid.gif",0) && animation.count()==1,"GIF timing validation");
