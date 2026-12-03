# Sviluppo di giochi con ChucK

I 91 tutorial coprono i tre elenchi di argomenti. Ogni file illustra la tecnica nei commenti e contiene un esempio eseguibile con gli input già impostati. Parti dal comportamento osservabile, poi modifica i valori indicati e rilancia lo script.

## Avvio rapido

Dalla radice del repository, con ChucK 1.5.5.9 sul PATH:

```powershell
chuck --silent examples/GameDevelopment/generi/avventuraPuntaEClicca.ck
chuck --silent examples/GameDevelopment/generi/avventuraPuntaEClicca.ck:13
chuck --silent examples/GameDevelopment/tecniche/salto.ck
New-Item -ItemType Directory -Force build
chuck --silent examples/GameDevelopment/grafica/illuminazionePerPixel.ck:build/sfera.ppm
```

- **Generi.** Prototipi da console con sequenze di azioni. La prima avventura apre l'uscita raccogliendo un prisma. Con `:13` il portale resta chiuso. I commenti dei singoli file indicano quali argomenti accettano.
- **Grafica.** Gli script producono immagini RGB a 64 × 48 pixel in memoria. Passa un percorso relativo per salvare il fotogramma finale in formato PPM P3. Senza argomento stampano dimensioni e checksum. Gli esempi usano rasterizzazione su CPU, scene procedurali e approssimazioni didattiche. Il volume d'ombra è una sezione 2D, la radiosità usa fattori di forma prefissati e l'acqua mostra un modello a onde.
- **Tecniche di programmazione.** Le tracce in console mostrano le transizioni di stato a partire da input ripetibili. Le sequenze mostrano come alimentare la logica con eventi del controller, indipendentemente da come il gioco raccoglie quegli eventi. Per collegare una tastiera, usa `Hid.openKeyboard()`, attendi eventi su `Hid` e passa alla simulazione gli stati costruiti dai messaggi `HidMsg`. Mantieni l'avanzamento di `now` nel ciclo a passo fisso.

Gli esempi usano ChucK e il buffer RGB condiviso in [Tela.ck](supporto/Tela.ck). Le immagini sono generate interamente dal codice. Le verifiche su Windows eseguono ciascun tutorial e controllano l'output PPM dei 35 esempi grafici.

## Generi (16)

| Argomento | Tutorial |
| --- | --- |
| Point and click adventure | [avventuraPuntaEClicca.ck](generi/avventuraPuntaEClicca.ck) |
| Beat em up match | [incontroDiLotta.ck](generi/incontroDiLotta.ck) |
| Beat em up scrolling | [picchiaduroAScorrimento.ck](generi/picchiaduroAScorrimento.ck) |
| Breakout | [rompimattoni.ck](generi/rompimattoni.ck) |
| Match 3 | [trisDiGemme.ck](generi/trisDiGemme.ck) |
| Maze - Eat em up | [labirintoConRaccolta.ck](generi/labirintoConRaccolta.ck) |
| Platform | [piattaforme.ck](generi/piattaforme.ck) |
| Racer | [corsa.ck](generi/corsa.ck) |
| RPG | [giocoDiRuolo.ck](generi/giocoDiRuolo.ck) |
| RTS | [strategiaInTempoReale.ck](generi/strategiaInTempoReale.ck) |
| Runner | [corsaAutomatica.ck](generi/corsaAutomatica.ck) |
| Shoot em up | [sparatuttoAScorrimento.ck](generi/sparatuttoAScorrimento.ck) |
| Stealth | [infiltrazione.ck](generi/infiltrazione.ck) |
| Tetraminos | [tetramini.ck](generi/tetramini.ck) |
| Tower defense | [difesaATorri.ck](generi/difesaATorri.ck) |
| Tycoon | [gestionale.ck](generi/gestionale.ck) |

[Elenco degli argomenti di partenza](https://docs.google.com/document/d/1mEM2m5GoTc1KPWfBa7soTrVU3cZmM6I3/edit)

## Grafica (35)

| Argomento | Tutorial |
| --- | --- |
| Destroy level’s pixels | [distruggerePixel.ck](grafica/distruggerePixel.ck) |
| Cut scenes | [sequenzaNarrativa.ck](grafica/sequenzaNarrativa.ck) |
| Pause game | [pausa.ck](grafica/pausa.ck) |
| Replay last actions | [riprodurreAzioni.ck](grafica/riprodurreAzioni.ck) |
| Per pixel lighting | [illuminazionePerPixel.ck](grafica/illuminazionePerPixel.ck) |
| Radiosity | [radiosita.ck](grafica/radiosita.ck) |
| Shadow volume | [volumeOmbra.ck](grafica/volumeOmbra.ck) |
| Multi-texturing | [textureMultiple.ck](grafica/textureMultiple.ck) |
| Bumpmapping | [mappaRilievo.ck](grafica/mappaRilievo.ck) |
| Mipmapping | [mipmap.ck](grafica/mipmap.ck) |
| Projected textures | [textureProiettata.ck](grafica/textureProiettata.ck) |
| Render-to-texture | [renderSuTexture.ck](grafica/renderSuTexture.ck) |
| Fonts | [fontBitmap.ck](grafica/fontBitmap.ck) |
| GUI | [interfacciaGrafica.ck](grafica/interfacciaGrafica.ck) |
| Octrees/Quadtrees | [alberiSpaziali.ck](grafica/alberiSpaziali.ck) |
| IK | [cinematicaInversa.ck](grafica/cinematicaInversa.ck) |
| Skeletal animation | [animazioneScheletro.ck](grafica/animazioneScheletro.ck) |
| Animation blending | [miscelareAnimazioni.ck](grafica/miscelareAnimazioni.ck) |
| Mesh skinning | [skinning.ck](grafica/skinning.ck) |
| Tesselation | [tassellazione.ck](grafica/tassellazione.ck) |
| Splines/Patches | [splineEPatch.ck](grafica/splineEPatch.ck) |
| Terrains | [terreno.ck](grafica/terreno.ck) |
| Environment mapping | [mappaAmbiente.ck](grafica/mappaAmbiente.ck) |
| Lens flares | [riflessiObiettivo.ck](grafica/riflessiObiettivo.ck) |
| Billboards | [billboard.ck](grafica/billboard.ck) |
| Particles | [particelle.ck](grafica/particelle.ck) |
| Motion blur | [mosso.ck](grafica/mosso.ck) |
| Fog | [nebbia.ck](grafica/nebbia.ck) |
| Mirror | [specchio.ck](grafica/specchio.ck) |
| Sky (sun/moon, day/night) | [cieloGiornoENotte.ck](grafica/cieloGiornoENotte.ck) |
| Water (fluids in general) | [acqua.ck](grafica/acqua.ck) |
| Fire | [fuoco.ck](grafica/fuoco.ck) |
| Explosions | [esplosione.ck](grafica/esplosione.ck) |
| Decals | [decalcomanie.ck](grafica/decalcomanie.ck) |
| Weather (snow, rain, clouds, wind) | [meteo.ck](grafica/meteo.ck) |

[Elenco degli argomenti di partenza](https://docs.google.com/document/d/1a9xBMZHhgUjAH5Ib6W_plnshNs6Ktx7n/edit)

## Tecniche di programmazione (40)

| Argomento | Tutorial |
| --- | --- |
| Hold scrolling until actions are performed | [bloccareScorrimento.ck](tecniche/bloccareScorrimento.ck) |
| Switch level | [cambiareLivello.ck](tecniche/cambiareLivello.ck) |
| Detect key combo (key in controllers) | [combinazioneTasti.ck](tecniche/combinazioneTasti.ck) |
| Player select (player avatar) | [scegliereAvatar.ck](tecniche/scegliereAvatar.ck) |
| Keep pressing a key to raise a energy bar (the more you press, the more the bar raises) | [caricareEnergia.ck](tecniche/caricareEnergia.ck) |
| “Transfer” a counter to another, with animation | [trasferireContatore.ck](tecniche/trasferireContatore.ck) |
| “Detect” my position (first, second, etc) and if I’m getting the wrong way (in racing games) | [classificaESensoDiMarcia.ck](tecniche/classificaESensoDiMarcia.ck) |
| Show my enemy’s energy, the enemy I’m attacking | [energiaNemicoAttaccato.ck](tecniche/energiaNemicoAttaccato.ck) |
| Correctly manage shooting (I’m told I should use a straight line and a particle effect) | [tiroSegmento.ck](tecniche/tiroSegmento.ck) |
| Manage moving platforms | [piattaformaMobile.ck](tecniche/piattaformaMobile.ck) |
| How demo mode works (the computer shows game play examples) | [modalitaDemo.ck](tecniche/modalitaDemo.ck) |
| Detect if I performed goal, slam, etc (in sport games) | [rilevareGol.ck](tecniche/rilevareGol.ck) |
| Check points (you restore your game here at death and are respawned here) | [checkpoint.ck](tecniche/checkpoint.ck) |
| Rock, Paper, Scissors (being strong against some opponents, but weak against others) | [sassoCartaForbici.ck](tecniche/sassoCartaForbici.ck) |
| Customize keys controls | [personalizzareControlli.ck](tecniche/personalizzareControlli.ck) |
| One way scrolling (no way back) | [scorrimentoUnidirezionale.ck](tecniche/scorrimentoUnidirezionale.ck) |
| Detect if I stomp over an object | [atterrareSuOggetto.ck](tecniche/atterrareSuOggetto.ck) |
| Detect if I stomp below an object | [urtareDalBasso.ck](tecniche/urtareDalBasso.ck) |
| Smart bomb (kill all enemies actually visible in the screen, in case of bosses, heavily damage them) | [bombaASchermo.ck](tecniche/bombaASchermo.ck) |
| Scrolling one screen at a time | [scorrimentoPerStanze.ck](tecniche/scorrimentoPerStanze.ck) |
| My character dies and falls from the screen, no scrolling | [cadutaFuoriSchermo.ck](tecniche/cadutaFuoriSchermo.ck) |
| Hold an object, then release it dropping it | [raccogliereELasciare.ck](tecniche/raccogliereELasciare.ck) |
| Shooting changes projectile shape | [formeProiettile.ck](tecniche/formeProiettile.ck) |
| Shooting is homing | [proiettileGuidato.ck](tecniche/proiettileGuidato.ck) |
| Manage jump correctly | [salto.ck](tecniche/salto.ck) |
| Manage high scores | [record.ck](tecniche/record.ck) |
| Manage resource loading, with a loading screen | [schermataCaricamento.ck](tecniche/schermataCaricamento.ck) |
| Glasses and other breakable objects | [oggettiFrangibili.ck](tecniche/oggettiFrangibili.ck) |
| Swim in liquids | [nuoto.ck](tecniche/nuoto.ck) |
| Door and key mechanics | [portaEChiave.ck](tecniche/portaEChiave.ck) |
| Get on/off vehicles | [salireEScendereVeicolo.ck](tecniche/salireEScendereVeicolo.ck) |
| Attach objects to limbs | [agganciareOggettoArto.ck](tecniche/agganciareOggettoArto.ck) |
| Vehicles physics (Air/[over/under]Water/Land) | [fisicaVeicoli.ck](tecniche/fisicaVeicoli.ck) |
| Movable objects | [oggettiSpostabili.ck](tecniche/oggettiSpostabili.ck) |
| Stairs and similar | [scale.ck](tecniche/scale.ck) |
| Game loop + Pause (fixed framerate) | [cicloFissoEPausa.ck](tecniche/cicloFissoEPausa.ck) |
| Climb (eg, on ladders) | [arrampicarsi.ck](tecniche/arrampicarsi.ck) |
| Hang (eg, on edges) | [appendersi.ck](tecniche/appendersi.ck) |
| Glide (eg, on ice) | [scivolare.ck](tecniche/scivolare.ck) |
| Radar system (mini map) | [minimappa.ck](tecniche/minimappa.ck) |

[Elenco degli argomenti di partenza](https://docs.google.com/document/d/1scx1Gzaikml3MhxrUvSc1x2nS9SEJKna/edit)
