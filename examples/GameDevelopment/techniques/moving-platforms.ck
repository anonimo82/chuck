// Keep the passenger's offset by applying the platform's displacement while in contact. Once they separate, apply the character's own velocity.

0.0 => float piattaforma;
0.4 => float x;
for (0 => int i; i < 8; i++) {
    2.0 * Math.sin((i+1)*0.25) => float avanti;
    if (i < 5) avanti - piattaforma +=> x;
    avanti => piattaforma;
    0.1 +=> x;
    <<< "platform and passenger", piattaforma, x >>>;
}
