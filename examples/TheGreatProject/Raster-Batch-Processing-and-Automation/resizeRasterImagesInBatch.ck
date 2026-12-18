// GIM-35.02: apply the same thumbnail operation to a batch of buffers.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


RasterImage images[3];
RasterImage thumbnails[3];
for(0=>int i;i<images.size();i++) {
    check(images[i].create(8+2*i,4) && images[i].fill(40+20*i,80,120,255),"prepare the next image");
    check(images[i].thumbnail(thumbnails[i],4,4,1,0) &&
          thumbnails[i].width()==4,"create a thumbnail for this batch entry");
    <<< "batch entry, width and red sample",i,thumbnails[i].width(),thumbnails[i].pixelAt(0,0,0) >>>;
}
