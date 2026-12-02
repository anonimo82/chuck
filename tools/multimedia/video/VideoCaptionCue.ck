@import "./VideoFrameGraphics.ck";
@import "SubtitleIO";

public class VideoCaptionCue {
    int startMs;
    int endMs;
    int x;
    int y;
    int width;
    int height;
    VectorImage @ graphic;

    fun int configure(int beginMs, int finishMs, VectorImage artwork,
                      int left, int top, int wide, int high) {
        if(beginMs<0 || finishMs<=beginMs || artwork==null || wide<1 || high<1 ||
           wide>4096 || high>4096 || wide*high>4194304) return 0;
        beginMs=>startMs;
        finishMs=>endMs;
        left=>x;
        top=>y;
        wide=>width;
        high=>height;
        artwork @=> graphic;
        return 1;
    }

    fun int fromTrack(SubtitleTrack track, int index, string family, float size,
                      int weight, int italic, int color, float baseline,
                      int left, int top, int wide, int high) {
        if(track==null || index<0 || index>=track.count() ||
           wide<1 || high<1 || wide>4096 || high>4096 || wide*high>4194304) return 0;
        Math.round((track.startTime(index)*track.timeScale()+track.offset())*1000)$int=>int beginMs;
        Math.round((track.endTime(index)*track.timeScale()+track.offset())*1000)$int=>int finishMs;
        new VectorImage @=> VectorImage artwork;
        if(!artwork.create(wide,high) ||
           !artwork.addText(track.text(index),family,size,weight,italic,0,baseline,color,1.0)) return 0;
        return configure(beginMs,finishMs,artwork,left,top,wide,high);
    }

    // Apply every active cue in array order. The source remains usable as the output.
    fun static int render(VideoCaptionCue cues[], int positionMs,
                          RasterImage source, RasterImage result) {
        if(cues==null || positionMs<0 || !VideoFrameComposite.compatible(source,source) ||
           result==null) return 0;
        RasterImage staged;
        if(!staged.copyFrom(source,0)) return 0;
        for(0=>int i;i<cues.size();i++) {
            cues[i] @=> VideoCaptionCue cue;
            if(cue==null || cue.graphic==null) return 0;
            if(positionMs>=cue.startMs && positionMs<cue.endMs &&
               !VideoFrameGraphics.vectorOverlay(staged,cue.graphic,(positionMs-cue.startMs)/1000.0,
                                                cue.x,cue.y,cue.width,cue.height,1.0)) return 0;
        }
        return result.copyFrom(staged,1);
    }
}
