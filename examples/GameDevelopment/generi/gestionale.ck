// Aggiorna popolazione, posti lavoro e bilancio ogni mese. Usa c per costruire case e l per un laboratorio. Le tasse dipendono da quanti residenti lavorano.

"clc.l..." => string mosse;
if (me.args()) me.arg(0) => mosse;
12 => int soldi;
2 => int case;
1 => int laboratori;
2 => int residenti;
for (0 => int i; i < mosse.length(); i++) {
    mosse.charAt(i) => int t;
    if (t==99 && soldi>=5) {
        case++;
        5 -=> soldi;
    }
    if (t==108 && soldi>=7) {
        laboratori++;
        7 -=> soldi;
    }
    Math.min(2*case,residenti+1) $ int => residenti;
    Math.min(3*laboratori,residenti) $ int => int occupati;
    2*occupati-case-laboratori +=> soldi;
    <<< "mese, abitanti, occupati, bilancio",i+1,residenti,occupati,soldi >>>;
}
