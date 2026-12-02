@import "./VideoFrameChain.ck";
@import "./VideoTimelineBatch.ck";

fun void verify(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

class Lift extends VideoFrameEffect {
    KeyframeCurve curve;
    int calls;
    fun int process(RasterImage frame, float seconds) {
        calls++;
        return frame.setPixel(0,0,frame.pixelAt(0,0,0)+curve.valueAt(seconds)$int,0,0,255);
    }
}
class DoubleRed extends VideoFrameEffect {
    fun int process(RasterImage frame, float seconds) {
        return frame.setPixel(0,0,2*frame.pixelAt(0,0,0),0,0,255);
    }
}
class Invalid extends VideoFrameEffect {
    fun int process(RasterImage frame, float seconds) {
        frame.fill(0,0,0,255);
        return 0;
    }
}

RasterImage source, result;
source.create(8,8);
source.fill(20,0,0,255);
VideoFrameChain chain;
Lift lift;
DoubleRed doubleRed;
lift.curve.add(0,0,"linear");
lift.curve.add(1,20,"linear");
verify(chain.add(lift)==0 && chain.add(doubleRed)==1 &&
       chain.render(source,0.5,result) && result.pixelAt(0,0,0)==60 &&
       source.pixelAt(0,0,0)==20,"ordered effects with interpolated keyframes");
verify(chain.move(0,1) && chain.render(source,0.5,result) &&
       result.pixelAt(0,0,0)==50,"reorder effects");
verify(chain.enable(0,0) && chain.render(source,0.5,result) &&
       result.pixelAt(0,0,0)==30 && chain.bypass(1) &&
       chain.render(source,0.5,result) && result.pixelAt(0,0,0)==20 &&
       chain.bypass(0),"effect activation and chain bypass");
lift.calls=>int beforeCalls;
verify(chain.renderCached(source,5,0.5,1,result) &&
       chain.renderCached(source,5,0.5,1,result) &&
       result.pixelAt(0,0,0)==30 && lift.calls==beforeCalls+1 &&
       chain.cache.entryCount()==1,"reuse cached intermediate RGBA");
verify(chain.renderCached(source,5,1.0,1,result) && result.pixelAt(0,0,0)==40 &&
       source.setPixel(0,0,25,0,0,255) &&
       chain.renderCached(source,5,1.0,2,result) && result.pixelAt(0,0,0)==45 &&
       chain.enable(0,1) && chain.cache.entryCount()==0 &&
       chain.renderCached(source,5,1.0,2,result) && result.pixelAt(0,0,0)==70,
       "cache invalidation by time revision and chain configuration");
Invalid invalid;
verify(chain.add(invalid)==2 && !chain.render(source,0.5,result) &&
       result.pixelAt(0,0,0)==70,"failed effect leaves output intact");

VideoTimeline timeline;
verify(timeline.create(8,8,4,1,1,1,0) && timeline.addTrack()==0 &&
       timeline.still(source,4)==0 && timeline.place(0,0,0,0,4)==0,
       "render queue source");
int starts[0], counts[0];
string files[0];
for(0=>int i;i<2;i++) {
    starts << i*2; counts << 2;
    files << "segment-"+Std.itoa(i)+".mkv";
}
verify(VideoTimelineBatch.movies(timeline,starts,counts,null,files)==2 &&
       VideoTimelineBatch.movies(timeline,starts,counts,null,files)==0,
       "generated batch and exclusive output");
verify(MediaFileState.backup(files[0],"backup.mkv",0) &&
       !MediaFileState.backup(files[0],"backup.mkv",0) &&
       MediaFileState.restore("backup.mkv","recovered.mkv",0) &&
       VideoIO.width("recovered.mkv")==8 &&
       !MediaFileState.restore("backup.mkv","recovered.mkv",0),
       "persistent media backup and recovery");
verify(VideoTimelineBatch.transcode(files,["small-a.mkv","small-b.mkv"],4,4,"ffv1",0,0,2,0)==2 &&
       VideoIO.width("small-a.mkv")==4 && VideoIO.width("small-b.mkv")==4 &&
       VideoTimelineBatch.transcode(files,["new.mkv","small-b.mkv"],4,4,"ffv1",0,0,2,0)==1 &&
       VideoIO.width("new.mkv")==4,"batch transcode and completed count");
