@import "VideoIO";
@import "./MediaTimelineBounce.ck";

public class MediaTimelineVideo {
    MediaTimelineSession @ session;
    string videoPath;
    int offset;
    float fps;

    // Session samples at the first displayed image.
    fun int bind(MediaTimelineSession target, string path, int firstSample) {
        if(target==null || target.rate<1 || path==null || path.length()==0 ||
           firstSample< -1000000000 || firstSample>1000000000) return 0;
        VideoClip clip;
        if(!clip.load(path)) return 0;
        VideoIO.fps(path)=>float rate;
        if(!(rate>0.0)) return 0;
        target @=> session;
        path=>videoPath;
        firstSample=>offset;
        rate=>fps;
        return 1;
    }

    // Convert timestamps relative to the first displayed video image.
    fun int sampleAt(float elapsed) {
        if(session==null || !(elapsed>=0 && elapsed<=1000000000.0/session.rate)) return -1;
        return offset+(Math.round(elapsed*session.rate) $ int);
    }

    fun int extract(string path, int track) {
        if(session==null || path==null) return 0;
        return VideoIO.extractAudio(videoPath,path,track);
    }

    // Read a decoded track. The caller supplies any source stream offset.
    fun int decodedAudio(int track, AudioBuffer result) {
        if(session==null || result==null) return 0;
        for(auto asset : session.audio) if(result==asset) return 0;
        VideoAudio audio;
        if(!audio.load(videoPath,track)) return 0;
        float pcm[audio.frames()*audio.channels()];
        return audio.exportSamples(pcm) && result.importSamples(audio.sampleRate(),audio.channels(),pcm);
    }

    fun int muxFinal(string audioPath, string destination) {
        if(session==null || audioPath==null || destination==null) return 0;
        return VideoIO.muxAudio(videoPath,audioPath,destination);
    }

    fun int compatible(AudioBuffer audio) {
        return audio==null || (audio.loaded() && audio.sampleRate()==session.rate &&
              (audio.channels()==1 || audio.channels()==session.outputChannels));
    }

    // Write FFV1/PCM using the cumulative sample boundaries of the video writer.
    // Main audio is on the session timeline. Overlay offset is relative to video.
    fun int write(string destination, AudioBuffer main, float mainGain, AudioBuffer overlay,
                  int overlayOffset, float overlayGain) {
        if(session==null || destination==null || (main==null && overlay==null) ||
           !compatible(main) || !compatible(overlay) ||
           !(mainGain>=0 && mainGain<=16 && overlayGain>=0 && overlayGain<=16) ||
           overlayOffset< -1000000000 || overlayOffset>1000000000) return 0;
        Math.round(fps) $ int=>int rate;
        if(rate<1 || rate>120 || Math.fabs(rate-fps)>0.0001) return 0;
        VideoClip clip;
        if(!clip.load(videoPath)) return 0;
        clip.width()=>int width;
        clip.height()=>int height;
        session.outputChannels=>int channels;
        if(channels<1 || channels>2) return 0;
        VideoWriter writer;
        if(!writer.openAV(destination,width,height,rate,session.rate,channels)) return 0;
        int pixels[width*height*4];
        while(true) {
            // Container time bases can round constant-rate timestamps to milliseconds.
            if(clip.width()!=width || clip.height()!=height ||
               Math.fabs(clip.timeSeconds()-clip.frameIndex() $ float/rate)>0.0011 ||
               !clip.exportPixels(pixels)) { writer.abort(); return 0; }
            writer.nextAudioFrames()=>int frames;
            writer.audioFrames()=>int position;
            if(frames<1 || position<0) { writer.abort(); return 0; }
            float pcm[frames*channels];
            for(0=>int frame; frame<frames; frame++) {
                offset+position+frame=>int a;
                position+frame-overlayOffset=>int b;
                for(0=>int c; c<channels; c++) {
                    0.0=>float value;
                    if(main!=null && a>=0 && a<main.frames())
                        main.valueAt(a,(main.channels()==1 ? 0 : c))*mainGain +=> value;
                    if(overlay!=null && b>=0 && b<overlay.frames())
                        overlay.valueAt(b,(overlay.channels()==1 ? 0 : c))*overlayGain +=> value;
                    Math.max(-1.0,Math.min(1.0,value))=>pcm[frame*channels+c];
                }
            }
            if(!writer.appendAV(pixels,pcm)) { writer.abort(); return 0; }
            clip.next()=>int next;
            if(next<0) { writer.abort(); return 0; }
            if(next==0) return writer.finish();
        }
        return 0;
    }

    fun int writeSession(string destination, int tracks[], MediaMusicalTime map) {
        AudioBuffer main;
        if(session==null || !MediaTimelineBounce.mix(session,tracks,map,main)) return 0;
        return write(destination,main,1.0,null,0,0.0);
    }
}
