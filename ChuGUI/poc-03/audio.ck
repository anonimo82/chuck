SinOsc tone => dac;
0.015 => tone.gain;
440 => tone.freq;
repeat(6) {
    1::second => now;
    <<< "AUDIO_BEAT", now / ms >>>;
}
<<< "AUDIO_SURVIVED" >>>;
