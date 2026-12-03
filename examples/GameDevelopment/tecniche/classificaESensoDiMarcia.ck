// Ordina per progresso cumulativo sul giro. Usa il prodotto scalare con la tangente locale per rilevare il contromano.

[2,1,2,2] @=> int giri[];
[0.4,0.9,0.7,0.1] @=> float progressi[];
0 => int pilota;
1 => int posizione;
for (0 => int i; i < giri.size(); i++) {
    if (giri[i]+progressi[i] > giri[pilota]+progressi[pilota]) posizione++;
}
@(-2.0,1.0,0.0) => vec3 velocita;
@(1.0,0.0,0.0) => vec3 tangente;
<<< "posizione", posizione, "contromano", velocita.dot(tangente) < -0.1 >>>;
