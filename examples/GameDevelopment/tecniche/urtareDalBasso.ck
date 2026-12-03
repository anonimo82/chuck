// Controlla se la testa attraversa il bordo inferiore in salita e se gli intervalli orizzontali si sovrappongono.

1.5 => float testaPrima;
4.0 => float testaDopo;
3.0 => float fondo;
2.0 => float sinistra;
2.6 => float destra;
<<< "blocco colpito", testaPrima <= fondo && testaDopo >= fondo && destra > 2.5 && sinistra < 4 >>>;
