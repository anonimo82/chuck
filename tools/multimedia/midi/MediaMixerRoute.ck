public class MediaMixerRoute {
    int from;
    int to;
    int sourceChannel;
    int targetChannel;
    int stage;
    UGen @ input;
    UGen @ output;
    Gain send;

    fun void patch(UGen source, UGen destination, float level) {
        source @=> input;
        destination @=> output;
        level=>send.gain;
        input=>send=>output;
    }

    fun void disconnect() {
        input =< send;
        send =< output;
    }
}
