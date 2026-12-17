// Check whether the head crosses the lower edge while rising and whether the horizontal intervals overlap.

1.5 => float testaPrima;
4.0 => float testaDopo;
3.0 => float fondo;
2.0 => float sinistra;
2.6 => float destra;
<<< "block hit", testaPrima <= fondo && testaDopo >= fondo && destra > 2.5 && sinistra < 4 >>>;
