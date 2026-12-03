// AUD-64.04: reorder audio effects.
@import "../../../tools/multimedia/audio/AudioWaveChain.ck";
@import "../../../tools/multimedia/audio/AudioWaveEffects.ck";
@import "../../../tools/multimedia/audio/AudioWaveLevels.ck";

class ClipSignal extends AudioWaveEffect {
    fun int process(AudioBuffer audio) { return AudioWaveEffects.shape(audio,0,4.0); }
}
class Attenuate extends AudioWaveEffect {
    fun int process(AudioBuffer audio) { return AudioWaveLevels.gain(audio,0.5); }
}

AudioBuffer source, result;
source.importSamples(8000,1,[0.3,0.41,0.75]);
AudioWaveChain chain;
ClipSignal clip;
Attenuate attenuate;
chain.add(clip);
chain.add(attenuate);
chain.render(source,result);
<<< "before moving", result.sampleAt(0,0) >>>;
chain.move(0,1);
chain.render(source,result);
<<< "original and processed first sample", source.sampleAt(0,0), result.sampleAt(0,0) >>>;
