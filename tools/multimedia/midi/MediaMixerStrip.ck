@import "KeyframeIO";

public class MediaMixerStrip {
    Gain input[2], pre[2], matrix[4], post[2];
    UGen @ insertion[2];
    KeyframeCurve automation;
    int role;
    int mono;
    int muted;
    int solo;
    int armed;
    1.0 => float gain;
    1.0 => float vca;
    1.0 => float width;
    float position;

    input[0] => pre[0];
    input[1] => pre[1];
    pre[0] => matrix[0] => post[0];
    pre[0] => matrix[1] => post[1];
    pre[1] => matrix[2] => post[0];
    pre[1] => matrix[3] => post[1];
    refresh(1);

    fun int insert(int channel, UGen processor) {
        if(channel<0 || channel>1 || processor==input[channel] || processor==pre[channel])
            return 0;
        if(insertion[channel]==processor) return 1;
        if(insertion[channel]!=null) {
            input[channel] =< insertion[channel];
            insertion[channel] =< pre[channel];
        } else input[channel] =< pre[channel];
        processor @=> insertion[channel];
        if(processor==null) input[channel] => pre[channel];
        else input[channel] => processor => pre[channel];
        return 1;
    }

    fun int spatial(int isMono, float pan, float stereoWidth) {
        if((isMono!=0 && isMono!=1) ||
           !(pan>= -1.0 && pan<=1.0 && stereoWidth>=0.0 && stereoWidth<=2.0)) return 0;
        isMono=>mono;
        pan=>position;
        stereoWidth=>width;
        return 1;
    }

    fun void refresh(int audible) {
        0.0=>float level;
        if(audible && !muted) gain*vca=>level;
        if(mono) {
            (position+1.0)*pi*0.25=>float angle;
            level*Math.cos(angle)=>matrix[0].gain;
            level*Math.sin(angle)=>matrix[1].gain;
            0.0=>matrix[2].gain=>matrix[3].gain;
        } else {
            level*(1.0-Math.max(0.0,position))=>float left;
            level*(1.0+Math.min(0.0,position))=>float right;
            0.5*(1.0+width)*left=>matrix[0].gain;
            0.5*(1.0-width)*right=>matrix[1].gain;
            0.5*(1.0-width)*left=>matrix[2].gain;
            0.5*(1.0+width)*right=>matrix[3].gain;
        }
    }

    fun int automate(float time) {
        automation.valueAt(time)=>float value;
        if(!(value>=0.0 && value<=16.0)) return 0;
        value=>gain;
        return 1;
    }
}
