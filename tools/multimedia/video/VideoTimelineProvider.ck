@import "RasterIO";

public class VideoTimelineProvider {
    fun int contains(VideoTimelineProvider provider, int depth) { return this==provider || depth>=16; }
    fun int nestingDepth(int depth) { return 0; }
    fun int providerRender(int frameIndex, int useProxy, RasterImage result, int depth) { return 0; }
    fun VideoTimelineProvider providerCopy() { return null; }
}
