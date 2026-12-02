@import "./VideoFrameHistory.ck";
@import "./VideoFrameMotion.ck";

fun void verify(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

fun int channel(RasterImage frame, int x, int y, int c) {
    int pixels[frame.width()*frame.height()*4];
    if(!frame.exportPixels(pixels)) return -1;
    return pixels[(y*frame.width()+x)*4+c];
}

RasterImage source, result;
source.create(7,7);
source.fill(0,0,0,255);
source.setPixel(2,3,200,30,10,255);
verify(VideoFrameComposite.transform(source,result,0,0,0,2) && channel(result,1,3,0)==200 &&
       VideoFrameComposite.transform(source,result,0,0,90,1) && channel(result,3,2,0)==200 &&
       VideoFrameComposite.transform(source,result,1,-1,0,1) && channel(result,3,2,0)==200,
       "scale rotation and translation");
verify(result.copyFrom(source,1) && result.warpMatrix(7,7,[-1.0,0.0,6.0,0.0,1.0,0.0,0.0,0.0,1.0],0,0) &&
       channel(result,4,3,0)==200 && result.crop(4,3,1,1) && channel(result,0,0,0)==200,
       "reflect and crop");
verify(result.copyFrom(source,1) && result.warpMatrix(7,7,[1.0,0.0,0.0,0.0,1.0,0.0,0.2,0.0,1.0],0,0) &&
       channel(result,3,5,0)==200, "perspective mapping");
for(3=>int mode;mode<=5;mode++)
    verify(result.copyFrom(source,1) && result.distortGeometry(mode,[3.0,3.0,3.0,1.0,0.5],1,1),
           "wave ripple and deformation mode "+mode);
float offsets[98];
for(0=>int i;i<offsets.size();2+=>i) -1.0=>offsets[i];
verify(result.copyFrom(source,1) && result.warpDisplacement(7,7,offsets,0,0) &&
       channel(result,3,3,0)==200, "displacement map");

VideoFrameColor.coverage(source,null) @=> float full[];
float empty[0];
verify(result.copyFrom(source,1) && result.adjustTone(full,7,[2.0]) &&
       channel(result,2,3,0)==255, "posterize");
verify(result.copyFrom(source,1) && result.artisticEffect(full,1,2,42,[0.5,0.5,0.5],1),
       "cartoon");
verify(result.copyFrom(source,1) && result.filterSpatial(full,6,2,1.0,empty) &&
       channel(result,2,3,0)!=200, "pixelize");
verify(result.copyFrom(source,1) && result.adjustTone(full,10,
       [0.393,0.769,0.189,0.349,0.686,0.168,0.272,0.534,0.131]) &&
       channel(result,2,3,0)>channel(result,2,3,1) &&
       channel(result,2,3,1)>channel(result,2,3,2), "sepia");
verify(result.copyFrom(source,1) && result.lightAndShadow(full,6,0,[0.0,0.0,1.0,1.0,1.0,1.0],1.0) &&
       channel(result,0,0,0)>0, "emboss");
verify(result.copyFrom(source,1) && result.detectEdges(full,1,2,1.0,1.0,1.0,0) &&
       channel(result,1,3,0)>0, "detect edges");
source.fill(20,20,20,255);
source.setPixel(2,3,200,200,200,255);
verify(result.copyFrom(source,1) && result.filterDetail(full,3,1,1.0) &&
       channel(result,2,3,0)==20, "reconstruct missing scanline");

VideoFrameHistory history;
RasterImage black, white;
black.create(1,1); black.fill(0,0,0,255);
white.create(1,1); white.fill(240,240,240,255);
verify(history.process(white,result,0,2,0.5) && history.process(black,result,0,2,0.5) &&
       channel(result,0,0,0)==120 && history.process(black,result,0,2,0.5) &&
       channel(result,0,0,0)==60 && history.process(black,result,0,2,0.5) &&
       channel(result,0,0,0)==0, "finite trail");
verify(history.process(white,result,1,1,0.5) && history.process(black,result,1,1,0.5) &&
       channel(result,0,0,0)==120 && history.process(black,result,1,1,0.5) &&
       channel(result,0,0,0)==60, "persistence");
verify(history.process(white,result,2,2,0) && history.process(black,result,2,2,0) &&
       channel(result,0,0,0)==240 && history.process(black,result,2,2,0) &&
       channel(result,0,0,0)==0, "strobe");
verify(history.process(white,result,3,1,0.25) && history.process(black,result,3,1,0.25) &&
       channel(result,0,0,0)==60 && history.process(black,result,3,1,0.25) &&
       channel(result,0,0,0)==0, "previous-frame blend");
verify(history.deflicker(white,result,0.5,1) && history.deflicker(black,result,0.5,1) &&
       channel(result,0,0,0)==120, "adaptive deflicker");
history.reset();
verify(history.deflicker(black,result,0.5,1) && channel(result,0,0,0)==0 &&
       !history.process(black,result,3,0,0.25), "history reset and validation");

source.fill(0,255,0,128);
source.setPixel(3,3,224,224,224,128);
verify(VideoFrameMatte.key(source,result,1,0,255,0,0.1,0.2,0) &&
       channel(result,0,0,3)==0 && channel(result,3,3,3)==128, "chroma key multiplies alpha");
verify(VideoFrameMatte.key(source,result,0,0,0,0,0.8,0.2,0) &&
       channel(result,0,0,3)==0 && channel(result,3,3,3)==50, "feathered luma key");
float mask[49];
verify(RasterIO.selectShape(7,7,1.0,1.0,5.0,5.0,0,mask) && VideoFrameMatte.apply(source,result,mask) &&
       channel(result,1,1,3)==128 && channel(result,0,0,3)==0, "rectangle matte");
verify(RasterIO.selectShape(7,7,1.0,1.0,5.0,5.0,1,mask) && VideoFrameMatte.apply(source,result,mask) &&
       channel(result,3,3,3)==128 && channel(result,1,1,3)==0, "ellipse matte");
verify(RasterIO.selectPolygon(7,7,[1.0,1.0,6.0,1.0,1.0,6.0],mask) &&
       VideoFrameMatte.apply(source,result,mask) && channel(result,2,2,3)==128 &&
       channel(result,5,5,3)==0, "polygon matte");
0.5=>mask[0];
verify(VideoFrameMatte.apply(source,result,mask) && channel(result,0,0,3)==64 &&
       !VideoFrameMatte.apply(source,result,[1.0]), "custom matte");
VectorImage shape;
shape.create(7,7);
shape.addRect(0,0,2,2,16777215,1);
verify(shape.setMotionPath([0],"M 1 1 L 4 4","matte.curve",0,16) &&
       VideoFrameMatte.animated(source,result,shape,0) &&
       channel(result,1,1,3)==128 && channel(result,4,4,3)==0 &&
       VideoFrameMatte.animated(source,result,shape,2) &&
       channel(result,1,1,3)==0 && channel(result,4,4,3)==128, "animated vector matte");

source.fill(0,0,0,255);
source.setPixel(3,3,233,45,24,255);
VideoFrameMotion motion;
int delta[2];
verify(motion.start(source,2,2,3,3,2) && motion.track(source,delta) &&
       delta[0]==0 && delta[1]==0, "stationary frame");
RasterImage moved;
verify(VideoFrameComposite.transform(source,moved,1,-1,0,1) && motion.track(moved,delta) &&
       delta[0]==1 && delta[1]==-1 && VideoFrameComposite.transform(source,moved,2,0,0,1) &&
       motion.track(moved,delta) && delta[0]==1 && delta[1]==1, "track a moving region");
verify(motion.stabilize(moved,result) && channel(result,3,3,0)==233, "stabilize translation");
