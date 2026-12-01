@import "AudioIO";

public class AudioWaveEffect {
    // Override to implement a processing stage.
    fun int process(AudioBuffer audio) { return audio!=null && audio.loaded(); }
}
