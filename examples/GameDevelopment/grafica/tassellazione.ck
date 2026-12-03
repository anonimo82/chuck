// Suddividi il dominio UV e spezza ogni quadrilatero in due triangoli. Valuta la deformazione della superficie sui vertici creati.

@import "../supporto/Tela.ck";
Tela tela;
tela.apri(64,48);
fun int quota(int x,int y) { return (y+3*Math.sin(x*0.21))$int; }
for (6 => int y; y<38; 8 +=> y)
    for (8 => int x; x<56; 8 +=> x) {
        tela.linea(x,quota(x,y),x+8,quota(x+8,y),@(0.3,0.85,1));
        tela.linea(x,quota(x,y),x,quota(x,y+8),@(0.45,0.65,0.9));
        tela.linea(x,quota(x,y),x+8,quota(x+8,y+8),@(0.85,0.4,0.7));
    }
tela.mostra(me);
