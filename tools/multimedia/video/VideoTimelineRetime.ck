@import "./VideoTimeline.ck";

public class VideoTimelineRetime {
    fun static int valid(VideoTimeline timeline, int id) {
        return timeline!=null && id>=0 && id<timeline.sources.size();
    }

    fun static RasterImage sample(VideoTimeline timeline, int id, int index) {
        return timeline.sources[id].frame(index,0,timeline.width,timeline.height,timeline.timeAt(index),0);
    }

    // Positions are source-frame coordinates. The result is a separate raster asset.
    fun static int remap(VideoTimeline timeline, int id, float positions[], int blend) {
        if(!valid(timeline,id) || positions==null || positions.size()<1 ||
           positions.size()>256 || timeline.width*timeline.height*positions.size()>16777216 ||
           (blend!=0 && blend!=1)) return -1;
        timeline.sources[id].length=>int length;
        for(auto position : positions)
            if(!(position>=0 && position<=length-1)) return -1;
        VideoTimelineSource output;
        timeline.width=>int width;
        timeline.height=>int height;
        for(auto position : positions) {
            Math.floor(position)$int=>int low;
            sample(timeline,id,low) @=> RasterImage source;
            RasterImage image;
            if(source==null || !image.copyFrom(source,0) || !image.resize(width,height)) return -1;
            if(blend && position>low) {
                sample(timeline,id,low+1) @=> RasterImage next;
                RasterImage target;
                if(next==null || !target.copyFrom(next,0) || !target.resize(width,height)) return -1;
                int right[width*height*4], pixels[width*height*4];
                if(!target.exportPixels(right) || !image.exportBlend(right,position-low,0,pixels) ||
                   !image.importPixels(width,height,pixels)) return -1;
            }
            output.frames << image;
        }
        output.frames.size()=>output.length;
        return timeline.addSource(output);
    }

    fun static int curve(VideoTimeline timeline, int id, KeyframeCurve mapping, int count, int blend) {
        if(timeline==null || mapping==null || count<1 || count>256) return -1;
        float positions[count];
        for(0=>int i;i<count;i++) mapping.valueAt(timeline.timeAt(i))=>positions[i];
        return remap(timeline,id,positions,blend);
    }

    // A negative step reverses the selected interval.
    fun static int rate(VideoTimeline timeline, int id, int first, int length, float step, int blend) {
        if(!valid(timeline,id) || first<0 || length<1 ||
           first>timeline.sources[id].length-length ||
           !(Math.fabs(step)>=0.015625 && Math.fabs(step)<=64)) return -1;
        if(Math.ceil(length/Math.fabs(step))>256) return -1;
        Math.ceil(length/Math.fabs(step))$int=>int count;
        float positions[count];
        for(0=>int i;i<count;i++) {
            Math.min(length-1,i*Math.fabs(step))=>float offset;
            first+(step>0?offset:length-1-offset)=>positions[i];
        }
        return remap(timeline,id,positions,blend);
    }

    fun static int freeze(VideoTimeline timeline, int id, int frame, int durationFrames) {
        if(!valid(timeline,id)) return -1;
        return timeline.still(sample(timeline,id,frame),durationFrames);
    }

    fun static int convert(VideoTimeline timeline, int id, int first, int length,
                           int fpsNumerator, int fpsDenominator, int blend) {
        if(timeline==null || fpsNumerator<1 || fpsNumerator>120000 ||
           fpsDenominator<1 || fpsDenominator>1001) return -1;
        return rate(timeline,id,first,length,
                    fpsNumerator$float*timeline.fpsDenominator/(fpsDenominator$float*timeline.fpsNumerator),blend);
    }

    fun static int stretchAudio(AudioBuffer source, float tempo, AudioBuffer result) {
        if(source==null || result==null || source==result) return 0;
        AudioBuffer copy;
        return copy.copyFrom(source) && copy.timePitch(tempo,tempo,1,1) && result.copyFrom(copy);
    }
}
