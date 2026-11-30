@import "ModelIO";
@import "KeyframeIO";

public class ModelClipSchedule {
    KeyframeSequence timeline;
    int clips[0];
    int repeats[0];

    fun int add(int clip, float start, float length, float offset, float rate, int loop) {
        if(clip<0 || (loop!=0 && loop!=1) || clips.size()!=timeline.count()) return -1;
        timeline.add(start,length,offset,rate) => int index;
        if(index<0) return -1;
        clips << clip;
        repeats << loop;
        return index;
    }

    fun int append(int clip, float length, float offset, float rate, int loop) {
        return add(clip,timeline.duration(),length,offset,rate,loop);
    }

    fun float clipTime(Model3D model, int index, float seconds) {
        model.animationDuration(clips[index]) => float length;
        timeline.localTime(index,seconds) => float phase;
        if(!(length>=0.0 && length<=1e12 && Math.fabs(phase)<=1e12)) return Math.sqrt(-1.0);
        if(repeats[index] && length>0.0) return phase-length*Math.floor(phase/length);
        return Math.max(0.0,Math.min(length,phase));
    }

    // At an overlap, weight interpolates from the first entry to the next.
    fun int apply(Model3D model, float seconds, float weight) {
        if(model==null || !(Math.fabs(seconds)<=1e12 && weight>=0.0 && weight<=1.0) ||
           timeline.count()!=clips.size() || repeats.size()!=clips.size()) return 0;
        -1 => int left;
        -1 => int right;
        for(0 => int i; i<clips.size(); i++) {
            if(!timeline.active(i,seconds)) continue;
            if(left<0) i => left;
            else if(right<0) i => right;
            else return 0;
        }
        if(left<0) return 0;
        clipTime(model,left,seconds) => float leftTime;
        if(!(leftTime>=0.0)) return 0;
        if(right<0) return model.sampleAnimation(clips[left],leftTime,0);
        clipTime(model,right,seconds) => float rightTime;
        if(!(rightTime>=0.0)) return 0;
        return model.blendAnimations(clips[left],leftTime,clips[right],rightTime,weight,0);
    }
}
