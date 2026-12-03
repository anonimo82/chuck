// Assegna forma e hitbox quando il proiettile nasce. Un cambio arma riguarda i nuovi proiettili e conserva quelli già animati.

["sfera", "onda", "freccia"] @=> string forme[];
[0.2,0.8,0.1] @=> float raggi[];
[0,2,1] @=> int tiri[];
for (0 => int i; i < tiri.size(); i++) {
    tiri[i] => int arma;
    <<< "proiettile", i, forme[arma], "raggio", raggi[arma] >>>;
}
