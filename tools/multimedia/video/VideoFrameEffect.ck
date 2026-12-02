@import "RasterIO";

public class VideoFrameEffect {
    // Override to process the staged frame. Time is measured in seconds.
    fun int process(RasterImage frame, float seconds) { return 1; }
}
