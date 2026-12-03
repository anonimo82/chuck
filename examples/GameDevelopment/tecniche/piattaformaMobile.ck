// Mantieni l'offset del passeggero trasferendo il delta della piattaforma durante il contatto. Al distacco applica solo la velocità del personaggio.

0.0 => float piattaforma;
0.4 => float x;
for (0 => int i; i < 8; i++) {
    2.0 * Math.sin((i+1)*0.25) => float avanti;
    if (i < 5) avanti - piattaforma +=> x;
    avanti => piattaforma;
    0.1 +=> x;
    <<< "piattaforma e passeggero", piattaforma, x >>>;
}
