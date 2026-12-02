@import "./VideoTimelineComposite.ck";

fun void verify(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

fun int color(RasterImage image, int x, int y) {
    int pixels[image.width()*image.height()*4];
    if(!image.exportPixels(pixels)) return -1;
    (y*image.width()+x)*4=>int i;
    return pixels[i]<<16 | pixels[i+1]<<8 | pixels[i+2];
}

RasterImage red, blue, result, mask, tinted, transparent;
red.create(5,5);
red.fill(255,0,0,255);
blue.create(5,5);
blue.fill(0,0,255,255);
mask.create(5,5);
mask.fill(0,0,0,255);
mask.fillRect(1,0,1,5,128,128,128,255);
mask.fillRect(2,0,3,5,255,255,255,255);
transparent.create(5,5);
transparent.fill(0,0,0,0);
verify(VideoFrameComposite.transition(red,blue,null,0,0.5,0,0,result) &&
       color(result,0,0)==0x800080 &&
       VideoFrameComposite.transition(transparent,blue,null,0,0.5,0,0,result) &&
       color(result,0,0)==0x0000ff, "crossfade uses premultiplied weights");
verify(VideoFrameComposite.transition(red,blue,null,1,0.4,0,0,result) &&
       color(result,0,0)==0x0000ff && color(result,4,0)==0xff0000 &&
       VideoFrameComposite.transition(red,blue,null,1,0.4,90,0,result) &&
       color(result,4,0)==0x0000ff && color(result,0,4)==0xff0000,
       "linear directional wipes");
verify(VideoFrameComposite.transition(red,blue,null,2,0.2,0,0,result) &&
       color(result,2,2)==0x0000ff && color(result,0,0)==0xff0000 &&
       VideoFrameComposite.transition(red,blue,null,3,0.5,0,0,result) &&
       color(result,2,0)==0x0000ff && color(result,0,0)==0xff0000,
       "radial and geometric wipes");
verify(VideoFrameComposite.transition(red,blue,mask,4,0.4,0,0,result) &&
       color(result,0,0)==0x0000ff && color(result,1,0)==0xff0000 &&
       VideoFrameComposite.transition(red,blue,mask,5,0,0,0,result) &&
       color(result,0,0)==0xff0000 && color(result,1,0)==0x7f0080 &&
       color(result,2,0)==0x0000ff, "luma threshold and continuous black-to-white mask");

verify(result.copyFrom(red,1) && VideoFrameComposite.overlay(result,blue,1,1,2,2,0.5,0) &&
       color(result,0,0)==0xff0000 && color(result,1,1)==0x800080,
       "scaled positioned overlay with alpha");
[7,8,1,2,3,4,5,6,9,10,11,12,13,14] @=> int modes[];
[0xff00ff,0xff0000,0,0xff00ff,0xff0000] @=> int expected[];
1=>int blendOK;
for(0=>int i;i<modes.size();i++) {
    if(!result.copyFrom(red,1) || !VideoFrameComposite.overlay(result,blue,0,0,5,5,1,modes[i]))
        0=>blendOK;
    if(i<expected.size() && color(result,0,0)!=expected[i]) 0=>blendOK;
}
verify(blendOK, "approved shared RGB blend modes");

RasterImage dot;
dot.create(5,5);
dot.fill(0,0,0,0);
dot.fillRect(2,1,1,1,255,0,0,255);
verify(VideoFrameComposite.transform(dot,result,1,0,0,1) && color(result,3,1)==0xff0000 &&
       VideoFrameComposite.transform(dot,result,0,0,90,1) && color(result,3,2)==0xff0000 &&
       VideoFrameComposite.transform(dot,result,0,0,0,2) && color(result,2,0)==0xff0000,
       "scroll rotate and zoom");
KeyframeCurve x,y,rotation,zoom;
x.add(0,0,"linear"); x.add(1,1,"linear");
y.add(0,0,"linear"); rotation.add(0,0,"linear"); zoom.add(0,1,"linear");
verify(VideoFrameComposite.animated(dot,result,1,x,y,rotation,zoom) &&
       color(result,3,1)==0xff0000 && color(dot,2,1)==0xff0000,
       "transform curves preserve the original frame");

RasterImage gray;
float noParams[0];
gray.create(5,5);
gray.fill(96,96,96,255);
verify(VideoFrameComposite.grade(gray,result,0,[0.25]) && color(result,0,0)>0x606060 &&
       VideoFrameComposite.grade(gray,result,1,[2.0]) && color(result,0,0)<0x606060 &&
       VideoFrameComposite.grade(gray,result,2,[1.0]) && color(result,0,0)>0x606060 &&
       VideoFrameComposite.grade(gray,result,3,[2.0]) && color(result,0,0)>0x606060 &&
       VideoFrameComposite.grade(gray,result,4,[0.0,0.8,1.0,0.0,1.0]) && color(result,0,0)>0x606060,
       "brightness contrast exposure gamma and levels");
verify(VideoFrameComposite.grade(gray,result,5,[0.5]) && color(result,0,0)>0x606060 &&
       VideoFrameComposite.grade(gray,tinted,6,[0.5]) && color(tinted,0,0)>0x606060 &&
       VideoFrameComposite.grade(tinted,result,7,noParams) &&
       color(result,0,0)!=color(tinted,0,0) && color(gray,0,0)==0x606060,
       "warmth tint and gray-world balance");

VideoTimeline timeline;
verify(timeline.create(5,5,24,1,1,1,0) && timeline.still(red,6)==0 &&
       timeline.still(blue,6)==1 && timeline.sequence([red,mask,blue])==2 &&
       VideoTimelineComposite.fade(timeline,0,0,3,0,1)==3 &&
       VideoTimelineComposite.fade(timeline,0,0,3,0,0)==4 &&
       color(timeline.sources[3].frames[0],0,0)==0 &&
       color(timeline.sources[4].frames[2],0,0)==0, "fade-in and fade-out use independent assets");
RasterImage black, white;
black.create(5,5); black.fill(0,0,0,255);
white.create(5,5); white.fill(255,255,255,255);
verify(timeline.sequence([black,mask,white])==5 &&
       VideoTimelineComposite.transition(timeline,0,1,5,0,0,0,3,5,0,0)==6 &&
       color(timeline.sources[6].frames[0],0,0)==0xff0000 &&
       color(timeline.sources[6].frames[1],1,0)==0x7f0080 &&
       color(timeline.sources[6].frames[2],0,0)==0x0000ff, "animated mask source samples per frame");
verify(timeline.addTrack()==0 && timeline.addTrack()==1 && timeline.addTrack()==2 &&
       timeline.place(0,0,0,0,6)==0 && timeline.place(1,1,0,3,3)==0 &&
       VideoTimelineComposite.between(timeline,0,0,1,0,2,-1,0,0,0)==0 &&
       timeline.render(4,0,result) && color(result,0,0)==0x800080 &&
       timeline.tracks[0].at(0).length==6 && timeline.tracks[1].at(0).start==3,
       "overlap associates ordered tracks without editing the inputs");
