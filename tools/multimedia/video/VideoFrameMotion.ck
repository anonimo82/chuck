@import "./VideoFrameComposite.ck";

public class VideoFrameMotion {
    RasterImage @ previous;
    int left;
    int top;
    int regionWidth;
    int regionHeight;
    int radius;
    int totalX;
    int totalY;

    fun int start(RasterImage frame, int x, int y, int width, int height, int searchRadius) {
        if(!VideoFrameComposite.compatible(frame,frame) ||
           x<0 || y<0 || width<1 || height<1 || x>=frame.width() || y>=frame.height() ||
           width>frame.width()-x || height>frame.height()-y ||
           width*height>16384 || searchRadius<1 || searchRadius>16) return 0;
        new RasterImage @=> RasterImage snapshot;
        if(!snapshot.copyFrom(frame,0)) return 0;
        snapshot @=> previous;
        x=>left;
        y=>top;
        width=>regionWidth;
        height=>regionHeight;
        searchRadius=>radius;
        0=>totalX=>totalY;
        return 1;
    }

    // Measure premultiplied RGBA error on the selected region for integer translations.
    // Positive offsets point right/down. Ties favor the smallest displacement.
    fun int track(RasterImage frame, int delta[]) {
        if(!VideoFrameComposite.compatible(previous,frame) || delta==null || delta.size()<2) return 0;
        frame.width()=>int width;
        frame.height()=>int height;
        int before[width*height*4], after[before.size()];
        if(!previous.exportPixels(before) || !frame.exportPixels(after)) return 0;
        0=>int bestX=>int bestY;
        1e30=>float bestError;
        for(-radius=>int dy;dy<=radius;dy++) {
            if(top+dy<0 || top+dy+regionHeight>height) continue;
            for(-radius=>int dx;dx<=radius;dx++) {
                if(left+dx<0 || left+dx+regionWidth>width) continue;
                0.0=>float error;
                for(0=>int y;y<regionHeight;y++) {
                    for(0=>int x;x<regionWidth;x++) {
                        ((top+y)*width+left+x)*4=>int p;
                        p+(dy*width+dx)*4=>int q;
                        // Compare premultiplied samples and include the alpha channel.
                        for(0=>int c;c<3;c++)
                            Math.abs(before[p+c]*before[p+3]-after[q+c]*after[q+3])+=>error;
                        255*Math.abs(before[p+3]-after[q+3])+=>error;
                    }
                }
                if(error<bestError || (error==bestError && dx*dx+dy*dy<bestX*bestX+bestY*bestY)) {
                    error=>bestError;
                    dx=>bestX;
                    dy=>bestY;
                }
            }
        }
        if(!previous.importPixels(width,height,after)) return 0;
        bestX=>delta[0];
        bestY=>delta[1];
        bestX+=>left;
        bestY+=>top;
        bestX+=>totalX;
        bestY+=>totalY;
        return 1;
    }

    // Call after tracking this frame. Align to the initial region position.
    fun int stabilize(RasterImage frame, RasterImage result) {
        if(!VideoFrameComposite.compatible(previous,frame)) return 0;
        return VideoFrameComposite.transform(frame,result,-totalX,-totalY,0,1);
    }
}
