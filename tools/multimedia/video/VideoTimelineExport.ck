@import "./VideoTimeline.ck";

public class VideoTimelineExport {
    fun static int validRange(VideoTimeline timeline, int start, int count) {
        return timeline!=null && start>=0 && count>0 && count<=timeline.durationFrames()-start;
    }

    // Audio, when supplied, starts at the beginning of the timeline.
    fun static int movie(VideoTimeline timeline, int start, int count, AudioBuffer audio, string path) {
        if(!validRange(timeline,start,count) ||
           timeline.fpsNumerator%timeline.fpsDenominator!=0) return 0;
        timeline.fpsNumerator/timeline.fpsDenominator=>int fps;
        VideoWriter writer;
        0=>int audioOffset;
        if(audio==null) {
            if(!writer.open(path,timeline.width,timeline.height,fps)) return 0;
        } else {
            if(!audio.loaded()) return 0;
            (start*audio.sampleRate()+fps/2)/fps=>audioOffset;
            if(audioOffset>audio.frames() ||
               (count*audio.sampleRate()+fps/2)/fps>audio.frames()-audioOffset ||
               !writer.openAV(path,timeline.width,timeline.height,fps,audio.sampleRate(),audio.channels()))
                return 0;
        }
        RasterImage image, flat;
        int pixels[timeline.width*timeline.height*4];
        if(!flat.create(timeline.width,timeline.height)) {
            writer.abort();
            return 0;
        }
        for(0=>int i;i<count;i++) {
            if(!timeline.render(start+i,0,image) || !image.exportPixels(pixels) ||
               !flat.fill(0,0,0,255) ||
               !flat.compositeMode(0,0,timeline.width,timeline.height,pixels,1.0,0) ||
               !flat.exportPixels(pixels)) {
                writer.abort();
                return 0;
            }
            if(audio==null) {
                if(writer.appendFrame(pixels)) continue;
            } else {
                writer.nextAudioFrames()=>int frames;
                if(frames>0 && frames<=audio.frames()-audioOffset) {
                    float samples[frames*audio.channels()];
                    for(0=>int frame;frame<frames;frame++)
                        for(0=>int channel;channel<audio.channels();channel++)
                            audio.sampleAt(audioOffset+frame,channel)=>samples[frame*audio.channels()+channel];
                    if(writer.appendAV(pixels,samples)) {
                        frames+=>audioOffset;
                        continue;
                    }
                }
            }
            writer.abort();
            return 0;
        }
        return writer.finish();
    }

    // Returns the number of images written. Each destination is created exclusively.
    fun static int images(VideoTimeline timeline, int start, int count, string prefix,
                          int firstNumber, int digits, string extension, int background) {
        if(!validRange(timeline,start,count) || firstNumber<0 || firstNumber>1000000000 ||
           digits<1 || digits>12 || (extension!=".png" && extension!=".jpg") ||
           background<0 || background>0xffffff) return 0;
        RasterImage image, flat;
        int pixels[timeline.width*timeline.height*4];
        if(extension==".jpg" && !flat.create(timeline.width,timeline.height)) return 0;
        for(0=>int i;i<count;i++) {
            Std.itoa(firstNumber+i)=>string number;
            while(number.length()<digits) "0"+number=>number;
            prefix+number+extension=>string path;
            if(!timeline.render(start+i,0,image)) return i;
            if(extension==".png") {
                if(!image.save(path)) return i;
            } else if(!flat.fill((background>>16)&255,(background>>8)&255,background&255,255) ||
                      !image.exportPixels(pixels) ||
                      !flat.compositeMode(0,0,timeline.width,timeline.height,pixels,1.0,0) ||
                      !flat.save(path)) return i;
        }
        return count;
    }
}
