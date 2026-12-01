@import "KeyframeIO";
@import "./MediaMixerStrip.ck";
@import "./MediaMixerRoute.ck";
@import "./MediaMidiEndpoint.ck";

public class MediaAutomationLane {
    KeyframeCurve curve;
    float origin;
    1.0 => float rate;
    float offset;

    fun float localTime(float timelineTime) {
        return MediaControl.localTime(timelineTime, origin, rate, offset);
    }

    fun float read(float timelineTime) {
        return curve.valueAt(localTime(timelineTime));
    }

    fun int write(float timelineTime, float value, string mode) {
        localTime(timelineTime) => float keyTime;
        for(0 => int index; index < curve.count(); index++) {
            if(curve.keyTime(index) == keyTime)
                return curve.set(index, keyTime, value, mode);
        }
        return curve.insert(keyTime, value, mode);
    }

    // Targets 0, 1 and 2 are gain, pan and mute.
    fun int apply(float timelineTime, MediaMixerStrip strip, int target) {
        if(strip == null || !curve.count()) return 0;
        read(timelineTime) => float value;
        if(target == 0 && value >= 0.0 && value <= 16.0) value => strip.gain;
        else if(target == 1) return strip.spatial(strip.mono, value, strip.width);
        else if(target == 2 && value >= 0.0 && value <= 1.0) (value >= 0.5) => strip.muted;
        else return 0;
        return 1;
    }

    fun int apply(float timelineTime, MediaMixerRoute route) {
        read(timelineTime) => float value;
        if(route == null || !curve.count() || !(value >= 0.0 && value <= 16.0)) return 0;
        value => route.send.gain;
        return 1;
    }

    // status includes the MIDI channel. For bend, the curve is 0..16383.
    // For CC and poly pressure selector is the controller or key number.
    fun int emit(float timelineTime, MediaMidiEndpoint endpoint, int status, int selector) {
        if(endpoint == null || !curve.count() || status < 0xa0 || status >= 0xf0 || selector < 0 || selector > 127) return 0;
        status & 0xf0 => int kind;
        read(timelineTime) => float value;
        if(!(value >= 0.0 && value <= (kind == 0xe0 ? 16383 : 127))) return 0;
        Math.round(value) $ int => int encoded;
        MidiMsg message;
        status => message.data1;
        if(kind == 0xe0) {
            encoded & 127 => message.data2;
            encoded >> 7 => message.data3;
        } else if(kind == 0xc0 || kind == 0xd0) encoded => message.data2;
        else {
            selector => message.data2;
            encoded => message.data3;
        }
        return endpoint.receive(message);
    }
}
