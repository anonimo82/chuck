@import "KeyframeIO";

public class MediaTimelineRegion {
    int source;
    int offset;
    int start;
    int length;
    int group;
    int priority;
    float opacity;
    1.0 => float gain;
    int fadeIn;
    int fadeOut;
    KeyframeCurve envelope;

    fun int set(int resource, int sourceStart, int position, int frames) {
        if(resource<0 || sourceStart<0 || position<0 || frames<1 ||
           sourceStart>1000000000-frames || position>1000000000-frames) return 0;
        resource=>source;
        sourceStart=>offset;
        position=>start;
        frames=>length;
        return 1;
    }

    fun MediaTimelineRegion duplicate() {
        MediaTimelineRegion copy;
        if(!copy.set(source,offset,start,length) || !copy.envelope.copyFrom(envelope)) return null;
        group=>copy.group;
        priority=>copy.priority;
        opacity=>copy.opacity;
        gain=>copy.gain;
        fadeIn=>copy.fadeIn;
        fadeOut=>copy.fadeOut;
        return copy;
    }
}
