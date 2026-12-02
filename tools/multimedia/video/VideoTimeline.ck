@import "VideoIO";
@import "./VideoTimelineSource.ck";
@import "./VideoTimelineMarker.ck";
@import "../midi/MediaTimelineSession.ck";
@import "../midi/MediaTimelineBounce.ck";

public class VideoTimeline extends VideoTimelineProvider {
    int width, height, fpsNumerator, fpsDenominator, pixelX, pixelY, scan;
    MediaTimelineSession sound;
    VideoTimelineSource @ sources[0];
    MediaTimelinePlaylist @ tracks[0];
    int visible[0], folders[0], audioMute[0], audioSolo[0];
    string folderNames[0];
    int parents[0];
    VideoTimelineMarker @ marks[0];

    fun int create(int w, int h, int numerator, int denominator, int parX, int parY, int fieldMode) {
        if(w<1 || w>4096 || h<1 || h>4096 || w*h>4194304 ||
           numerator<1 || numerator>120000 || denominator<1 || denominator>1001 ||
           numerator$float/denominator>120 || parX<1 || parX>10000 ||
           parY<1 || parY>10000 || fieldMode<0 || fieldMode>2) return 0;
        sources.clear(); tracks.clear(); visible.clear();
        folders.clear(); parents.clear(); folderNames.clear();
        audioMute.clear(); audioSolo.clear(); marks.clear();
        w=>width; h=>height; numerator=>fpsNumerator; denominator=>fpsDenominator;
        parX=>pixelX; parY=>pixelY; fieldMode=>scan;
        return sound.create(48000,2,480,120);
    }

    fun float imageAspect() { return height>0 ? width$float*pixelX/(height$float*pixelY) : -1.0; }

    fun float timeAt(int frame) {
        if(frame<0 || frame>1000000000 || fpsNumerator<1) return -1;
        return frame$float*fpsDenominator/fpsNumerator;
    }

    fun int frameAt(float timeValue) {
        if(!(timeValue>=0 && timeValue<=timeAt(1000000000))) return -1;
        return Math.floor(timeValue*fpsNumerator/fpsDenominator+0.000000001)$int;
    }

    fun int folder(string label, int parent) {
        if(!label.length() || parent< -1 || parent>=parents.size() || parents.size()>=256) return -1;
        folderNames << label; parents << parent;
        return parents.size()-1;
    }

    fun int addSource(VideoTimelineSource source) {
        if(width<1 || source==null || source.length<1 || sources.size()>=256) return -1;
        sources << source; folders << -1;
        return sources.size()-1;
    }

    fun int setFolder(int id, int collection) {
        if(id<0 || id>=sources.size() || collection< -1 || collection>=parents.size()) return 0;
        collection=>folders[id];
        return 1;
    }

    fun int sequence(RasterImage images[]) {
        if(images==null || images.size()<1 || images.size()>256) return -1;
        VideoTimelineSource source;
        0=>int pixels;
        for(auto image : images) {
            RasterImage snapshot;
            if(image==null || !image.loaded()) return -1;
            image.width()*image.height()+=>pixels;
            if(pixels>16777216 || !snapshot.copyFrom(image,0)) return -1;
            source.frames << snapshot;
        }
        source.frames.size()=>source.length;
        return addSource(source);
    }

    fun int still(RasterImage image, int frames) {
        if(image==null || frames<1 || frames>1000000000) return -1;
        VideoTimelineSource source;
        RasterImage snapshot;
        if(!snapshot.copyFrom(image,0)) return -1;
        source.frames << snapshot; frames=>source.length;
        return addSource(source);
    }

    fun int generated(VectorImage vector, int frames) {
        if(vector==null || frames<1 || frames>1000000000) return -1;
        VideoTimelineSource source;
        new VectorImage @=> source.generator;
        if(!source.generator.copyFrom(vector)) return -1;
        frames=>source.length;
        return addSource(source);
    }

    // Decode an explicit source range. Placement uses timeline frame coordinates.
    fun int video(string path, int first, int frames) {
        if(first<0 || first>100000 || frames<1 || frames>256) return -1;
        VideoClip clip;
        if(!clip.load(path) || clip.width()*clip.height()*frames>16777216) return -1;
        for(0=>int i;i<first;i++) if(clip.next()!=1) return -1;
        VideoTimelineSource source;
        for(0=>int i;i<frames;i++) {
            if(i && clip.next()!=1) return -1;
            if(clip.width()*clip.height()*frames>16777216) return -1;
            int pixels[clip.width()*clip.height()*4];
            RasterImage image;
            if(!clip.exportPixels(pixels) || !image.importPixels(clip.width(),clip.height(),pixels)) return -1;
            source.frames << image;
        }
        frames=>source.length;
        return addSource(source);
    }

    fun int makeProxy(int id, int maxWidth, int maxHeight, int filter) {
        if(id<0 || id>=sources.size() || maxWidth<1 || maxHeight<1 ||
           maxWidth>4096 || maxHeight>4096 || (filter!=0 && filter!=1)) return 0;
        sources[id] @=> VideoTimelineSource source;
        if(source.nested!=null) return 0;
        RasterImage @ replacement[0];
        if(source.generator!=null) {
            Math.min(1.0,Math.min(maxWidth$float/width,maxHeight$float/height))=>float scale;
            Math.max(1,Math.round(width*scale))$int=>int w;
            Math.max(1,Math.round(height*scale))$int=>int h;
            if(source.length>256 || w*h*source.length>16777216) return 0;
            for(0=>int i;i<source.length;i++) {
                source.frame(i,0,w,h,timeAt(i),0) @=> RasterImage proxy;
                if(proxy==null) return 0;
                replacement << proxy;
            }
        } else for(auto frame : source.frames) {
            RasterImage proxy;
            if(!frame.thumbnail(proxy,maxWidth,maxHeight,filter,0)) return 0;
            replacement << proxy;
        }
        replacement @=> source.proxies;
        return 1;
    }

    fun int addMarker(int first, int end, int category) {
        if(first<0 || end<first || end>1000000000 || category<0 || marks.size()>=4096) return -1;
        VideoTimelineMarker marker;
        first=>marker.first; end=>marker.end; category=>marker.category;
        marks << marker;
        return marks.size()-1;
    }

    fun int contains(VideoTimelineProvider provider, int depth) {
        if(this==provider || depth>=16) return 1;
        for(auto source : sources)
            if(source.nested!=null && source.nested.contains(provider,depth+1)) return 1;
        return 0;
    }

    fun int nestingDepth(int depth) {
        if(depth>=16) return depth;
        depth=>int level;
        for(auto source : sources) if(source.nested!=null)
            Math.max(level,source.nested.nestingDepth(depth+1))$int=>level;
        return level;
    }

    fun int nest(VideoTimeline child) {
        if(child==null || child.width<1 || child.durationFrames()<1 ||
           fpsNumerator*child.fpsDenominator!=child.fpsNumerator*fpsDenominator ||
           child.contains(this,0) || child.nestingDepth(0)>=15) return -1;
        VideoTimelineSource source;
        child @=> source.nested;
        child.durationFrames()=>source.length;
        return addSource(source);
    }

    fun VideoTimelineProvider providerCopy() { return duplicate(); }

    fun int addTrack() {
        if(width<1 || tracks.size()>=64) return -1;
        MediaTimelinePlaylist playlist;
        tracks << playlist; visible << 1;
        return tracks.size()-1;
    }

    fun int moveTrack(int from, int to) {
        if(from<0 || from>=tracks.size() || to<0 || to>=tracks.size()) return 0;
        tracks[from] @=> MediaTimelinePlaylist moving;
        visible[from]=>int show;
        (to>=from?1:-1)=>int step;
        for(from=>int i;i!=to;i+step=>i) {
            tracks[i+step] @=> tracks[i];
            visible[i+step]=>visible[i];
        }
        moving @=> tracks[to]; show=>visible[to];
        return 1;
    }

    fun int showTrack(int track, int show) {
        if(track<0 || track>=visible.size() || (show!=0 && show!=1)) return 0;
        show=>visible[track];
        return 1;
    }

    fun int place(int track, int id, int offset, int start, int count) {
        if(track<0 || track>=tracks.size() || id<0 || id>=sources.size() ||
           count<1 || offset<0 || offset>sources[id].length-count) return -1;
        tracks[track].add(id,offset,start,count)=>int slot;
        if(slot>=0) 1.0=>tracks[track].at(slot).opacity;
        return slot;
    }

    fun int durationFrames() {
        0=>int end;
        for(auto track : tracks) for(auto region : track.regions)
            Math.max(end,region.start+region.length)$int=>end;
        for(auto track : sound.tracks) if(!track.midi && track.selected()!=null)
            for(auto region : track.selected().regions) {
                (region.start+region.length)$float*fpsNumerator/(sound.rate$float*fpsDenominator)=>float converted;
                Math.max(end,Math.ceil(converted))$int=>end;
            }
        return end;
    }

    fun int render(int frameIndex, int useProxy, RasterImage result) {
        return providerRender(frameIndex,useProxy,result,0);
    }

    fun int providerRender(int frameIndex, int useProxy, RasterImage result, int depth) {
        if(depth<0 || depth>=16 || result==null || frameIndex<0 || frameIndex>=durationFrames() ||
           (useProxy!=0 && useProxy!=1)) return 0;
        RasterImage canvas;
        if(!canvas.create(width,height) || !canvas.fill(0,0,0,0)) return 0;
        int pixels[width*height*4];
        for(0=>int i;i<tracks.size();i++) if(visible[i]) {
            for(auto region : tracks[i].regions) {
                if(frameIndex<region.start || frameIndex>=region.start+region.length) continue;
                if(region.source<0 || region.source>=sources.size()) return 0;
                frameIndex-region.start+region.offset=>int sourceFrame;
                sources[region.source].frame(sourceFrame,useProxy,width,height,timeAt(sourceFrame),depth) @=> RasterImage source;
                RasterImage layer;
                if(source==null || !layer.copyFrom(source,0) || !layer.resize(width,height) ||
                   !layer.exportPixels(pixels) || !canvas.composite(0,0,width,height,pixels,region.opacity)) return 0;
            }
        }
        return result.copyFrom(canvas,1);
    }

    fun int compound(int start, int count) {
        if(start<0 || count<1 || count>256 || start>durationFrames()-count ||
           width*height*count>16777216) return -1;
        VideoTimelineSource source;
        for(0=>int i;i<count;i++) {
            RasterImage frame;
            if(!render(start+i,0,frame)) return -1;
            source.frames << frame;
        }
        count=>source.length;
        return addSource(source);
    }

    fun int addAudioTrack(int channels) {
        if(channels!=1 && channels!=2) return -1;
        sound.addTrack(channels,0)=>int index;
        if(index>=0) { audioMute << 0; audioSolo << 0; }
        return index;
    }

    fun int moveAudioTrack(int from, int to) {
        if(from<0 || from>=audioMute.size() || to<0 || to>=audioMute.size()) return 0;
        sound.tracks[from] @=> MediaTimelineTrack track;
        audioMute[from]=>int muted;
        audioSolo[from]=>int solo;
        (to>=from?1:-1)=>int step;
        for(from=>int i;i!=to;i+step=>i) {
            sound.tracks[i+step] @=> sound.tracks[i];
            audioMute[i+step]=>audioMute[i];
            audioSolo[i+step]=>audioSolo[i];
        }
        track @=> sound.tracks[to]; muted=>audioMute[to]; solo=>audioSolo[to];
        return 1;
    }

    fun int audioState(int track, int mute, int solo) {
        if(track<0 || track>=audioMute.size() || (mute!=0 && mute!=1) ||
           (solo!=0 && solo!=1)) return 0;
        mute=>audioMute[track]; solo=>audioSolo[track];
        return 1;
    }

    fun int mixAudio(int orderedTracks[], AudioBuffer result) {
        if(orderedTracks==null || result==null) return 0;
        int enabled[0];
        0=>int solo;
        for(auto value : audioSolo) if(value) 1=>solo;
        for(auto track : orderedTracks) {
            if(track<0 || track>=audioMute.size()) return 0;
            if(!audioMute[track] && (!solo || audioSolo[track])) enabled << track;
        }
        MediaMusicalTime map;
        return MediaTimelineBounce.mix(sound,enabled,map,result);
    }

    fun VideoTimeline duplicate() {
        if(nestingDepth(0)>=16) return null;
        new VideoTimeline @=> VideoTimeline copy;
        if(!copy.create(width,height,fpsNumerator,fpsDenominator,pixelX,pixelY,scan)) return null;
        sound.duplicate() @=> MediaTimelineSession cloned;
        if(cloned==null) return null;
        cloned @=> copy.sound;
        for(auto source : sources) {
            source.duplicate() @=> VideoTimelineSource item;
            if(item==null) return null;
            copy.sources << item;
        }
        for(auto track : tracks) {
            track.duplicate() @=> MediaTimelinePlaylist playlist;
            if(playlist==null) return null;
            copy.tracks << playlist;
        }
        for(auto item : visible) copy.visible << item;
        for(auto item : folders) copy.folders << item;
        for(auto item : parents) copy.parents << item;
        for(auto item : folderNames) copy.folderNames << item;
        for(auto item : audioMute) copy.audioMute << item;
        for(auto item : audioSolo) copy.audioSolo << item;
        for(auto mark : marks) copy.addMarker(mark.first,mark.end,mark.category);
        return copy;
    }
}
