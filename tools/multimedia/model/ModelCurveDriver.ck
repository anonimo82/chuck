@import "ModelIO";
@import "KeyframeIO";

public class ModelCurveDriver {
    // Override modify to compose other ChucK expressions or controls.
    fun float modify(float value, float seconds) { return value; }

    // Outside modes: hold, linear extension, cycle, ping-pong.
    fun float sample(KeyframeCurve curve, float seconds, int outside) {
        if(curve==null || curve.count()<1 || !(Math.fabs(seconds)<=1e12) || outside<0 || outside>3)
            return Math.sqrt(-1.0);
        curve.count()-1 => int last;
        curve.keyTime(0) => float begin;
        curve.keyTime(last) => float end;
        seconds => float query;
        if(last>0 && (seconds<begin || seconds>end)) {
            if(outside==1) {
                0 => int edge;
                1 => int neighbor;
                if(seconds>end) {
                    last => edge;
                    last-1 => neighbor;
                }
                (curve.keyValue(neighbor)-curve.keyValue(edge)) /
                    (curve.keyTime(neighbor)-curve.keyTime(edge)) => float slope;
                return modify(curve.keyValue(edge)+slope*(seconds-curve.keyTime(edge)),seconds);
            }
            if(outside>=2) {
                end-begin => float span;
                if(outside==3) 2.0 *=> span;
                (seconds-begin)-span*Math.floor((seconds-begin)/span) => float phase;
                if(outside==3 && phase>end-begin) span-phase => phase;
                begin+phase => query;
            }
        }
        return modify(curve.valueAt(query),seconds);
    }

    fun float noise(float seconds, float frequency, int seed) {
        if(!(Math.fabs(seconds)<=1e12 && frequency>0.0 && frequency<=1e9) ||
           !(Math.fabs(seconds*frequency)<=999999999.0)) return Math.sqrt(-1.0);
        // White-noise samples at adjacent cells with continuous interpolation.
        seconds*frequency => float position;
        Math.floor(position) => float cell;
        position-cell => float t;
        ModelIO.sampleTextureField(6,@(cell,0.0,0.0),seed,0.0) => float a;
        ModelIO.sampleTextureField(6,@(cell+1.0,0.0,0.0),seed,0.0) => float b;
        return 2.0*(a+(b-a)*t*t*(3.0-2.0*t))-1.0;
    }

    // Explicit dependency from one curve to one model translation axis.
    fun int translate(Model3D destination, int axis, KeyframeCurve curve, float seconds, int outside) {
        if(destination==null || axis<0 || axis>2) return 0;
        sample(curve,seconds,outside) => float value;
        if(!(Math.fabs(value)<=1e9)) return 0;
        if(axis==0) destination.x(value);
        else if(axis==1) destination.y(value);
        else destination.z(value);
        return 1;
    }
}
