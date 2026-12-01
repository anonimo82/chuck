@import "./AudioWaveAnalysis.ck";
@import "./AudioWaveMeter.ck";

public class AudioWaveAudit {
    // Five scalar statistics per channel in channel order.
    fun static float[] statistics(AudioBuffer audio) {
        float values[0];
        if(audio==null || !audio.loaded()) return values;
        for(0=>int channel; channel<audio.channels(); channel++)
            for(auto value : AudioWaveAnalysis.statistics(audio,channel,0,audio.frames())) values << value;
        return values;
    }

    // Decode the written file and check dimensions and processed PCM tolerances.
    fun static int verifyExport(AudioBuffer reference, string path, float maxPeak, float maxRms) {
        if(reference==null || !reference.loaded() || path==null ||
           !(maxPeak>=0 && maxPeak<=2 && maxRms>=0 && maxRms<=2)) return 0;
        AudioBuffer exported;
        if(!exported.load(path)) return 0;
        AudioWaveMeter.compare(reference,exported)=>vec3 errors;
        return errors.x>=0 && errors.x<=maxPeak && errors.y<=maxRms;
    }
}
