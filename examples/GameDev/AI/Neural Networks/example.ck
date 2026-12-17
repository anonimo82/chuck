fun float sigmoid(float value) { return 1.0 / (1.0 + Math.exp(-value)); }
fun float prediction(float sight, float sound, float weights[]) {
    return sigmoid(weights[0] * sight + weights[1] * sound + weights[2]);
}
[0.0,0.0,0.0] @=> float weights[];
[0.0,0.0,1.0,1.0] @=> float sight[];
[0.0,1.0,0.0,1.0] @=> float sound[];
[0.0,1.0,1.0,1.0] @=> float alert[];
for (int epoch; epoch < 300; epoch++) {
    for (int i; i < alert.size(); i++) {
        alert[i] - prediction(sight[i],sound[i],weights) => float error;
        0.3 * error * sight[i] +=> weights[0];
        0.3 * error * sound[i] +=> weights[1];
        0.3 * error +=> weights[2];
    }
}
for (int i; i < alert.size(); i++)
    <<< sight[i], sound[i], prediction(sight[i],sound[i],weights) >>>;
