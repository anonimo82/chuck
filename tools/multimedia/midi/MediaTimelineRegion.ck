public class MediaTimelineRegion {
    int source;
    int offset;
    int start;
    int length;

    fun int set(int resource, int sourceStart, int position, int frames) {
        if(resource<0 || sourceStart<0 || position<0 || frames<1 ||
           sourceStart>1000000000-frames || position>1000000000-frames) return 0;
        resource=>source;
        sourceStart=>offset;
        position=>start;
        frames=>length;
        return 1;
    }
}
