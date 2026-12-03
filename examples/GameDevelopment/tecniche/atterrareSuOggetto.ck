// Attraversa il bordo superiore solo in discesa. Interpola la X all'istante del contatto per evitare salti attraverso la piattaforma.

4.5 => float piediPrima;
1.5 => float piediDopo;
3.0 => float cima;
(cima - piediPrima)/(piediDopo - piediPrima) => float t;
1.0 + t*(4.0-1.0) => float x;
<<< "atterraggio", piediPrima >= cima && piediDopo <= cima && x >= 2 && x < 5, "x", x >>>;
