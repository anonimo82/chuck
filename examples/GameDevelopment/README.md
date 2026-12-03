# Game Development with ChucK

These 91 tutorials cover the three topic lists. Each file explains the technique in comments and includes a runnable example with preset inputs. Run it once to see what happens, then change the indicated values and run it again.

## Quick start

Run these commands from the repository root with ChucK 1.5.5.9 on your PATH.

```powershell
chuck --silent examples/GameDevelopment/generi/avventuraPuntaEClicca.ck
chuck --silent examples/GameDevelopment/generi/avventuraPuntaEClicca.ck:13
chuck --silent examples/GameDevelopment/tecniche/salto.ck
New-Item -ItemType Directory -Force build
chuck --silent examples/GameDevelopment/grafica/illuminazionePerPixel.ck:build/sfera.ppm
```

- **Genres.** Console prototypes run a sequence of actions. In the first adventure, collecting the prism unlocks the exit. With `:13`, the portal stays closed. Each script's comments describe the arguments it accepts.
- **Graphics.** The scripts render 64 × 48 RGB images in memory. Pass a relative path to save the final frame as a PPM P3 file. Without an argument, the scripts print the dimensions and checksum. The examples use CPU rasterization, procedural scenes, and simplified models. The shadow volume is a 2D cross section, radiosity uses fixed form factors, and water uses a wave model.
- **Programming techniques.** Console traces show state transitions driven by repeatable inputs. Use the same input sequences to feed controller events into the game logic. For keyboard input, call `Hid.openKeyboard()`, wait for events on `Hid`, and pass state derived from `HidMsg` messages into the simulation. Keep advancing `now` in the fixed-step loop.

The examples use ChucK and the shared RGB buffer in [Tela.ck](supporto/Tela.ck). The code generates all images. Windows verification runs every tutorial and checks the PPM output of all 35 graphics examples.

## Genres (16)

| Topic | Tutorial |
| --- | --- |
| Point and click adventure | [avventuraPuntaEClicca.ck](generi/avventuraPuntaEClicca.ck) |
| One-on-one fighting | [incontroDiLotta.ck](generi/incontroDiLotta.ck) |
| Side-scrolling beat ’em up | [picchiaduroAScorrimento.ck](generi/picchiaduroAScorrimento.ck) |
| Breakout | [rompimattoni.ck](generi/rompimattoni.ck) |
| Match 3 | [trisDiGemme.ck](generi/trisDiGemme.ck) |
| Maze collection game | [labirintoConRaccolta.ck](generi/labirintoConRaccolta.ck) |
| Platform | [piattaforme.ck](generi/piattaforme.ck) |
| Racer | [corsa.ck](generi/corsa.ck) |
| RPG | [giocoDiRuolo.ck](generi/giocoDiRuolo.ck) |
| RTS | [strategiaInTempoReale.ck](generi/strategiaInTempoReale.ck) |
| Runner | [corsaAutomatica.ck](generi/corsaAutomatica.ck) |
| Shoot ’em up | [sparatuttoAScorrimento.ck](generi/sparatuttoAScorrimento.ck) |
| Stealth | [infiltrazione.ck](generi/infiltrazione.ck) |
| Tetrominoes | [tetramini.ck](generi/tetramini.ck) |
| Tower defense | [difesaATorri.ck](generi/difesaATorri.ck) |
| Tycoon | [gestionale.ck](generi/gestionale.ck) |

[Source topic list](https://docs.google.com/document/d/1mEM2m5GoTc1KPWfBa7soTrVU3cZmM6I3/edit)

## Graphics (35)

| Topic | Tutorial |
| --- | --- |
| Destroy level’s pixels | [distruggerePixel.ck](grafica/distruggerePixel.ck) |
| Cut scenes | [sequenzaNarrativa.ck](grafica/sequenzaNarrativa.ck) |
| Pause game | [pausa.ck](grafica/pausa.ck) |
| Replay last actions | [riprodurreAzioni.ck](grafica/riprodurreAzioni.ck) |
| Per-pixel lighting | [illuminazionePerPixel.ck](grafica/illuminazionePerPixel.ck) |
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
| Tessellation | [tassellazione.ck](grafica/tassellazione.ck) |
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

[Source topic list](https://docs.google.com/document/d/1a9xBMZHhgUjAH5Ib6W_plnshNs6Ktx7n/edit)

## Programming Techniques (40)

| Topic | Tutorial |
| --- | --- |
| Hold scrolling until actions are performed | [bloccareScorrimento.ck](tecniche/bloccareScorrimento.ck) |
| Switch level | [cambiareLivello.ck](tecniche/cambiareLivello.ck) |
| Detect controller button combinations | [combinazioneTasti.ck](tecniche/combinazioneTasti.ck) |
| Select a player avatar | [scegliereAvatar.ck](tecniche/scegliereAvatar.ck) |
| Charge an energy bar with repeated presses | [caricareEnergia.ck](tecniche/caricareEnergia.ck) |
| Animate a transfer between counters | [trasferireContatore.ck](tecniche/trasferireContatore.ck) |
| Track race position and detect wrong-way travel | [classificaESensoDiMarcia.ck](tecniche/classificaESensoDiMarcia.ck) |
| Show the targeted enemy’s health | [energiaNemicoAttaccato.ck](tecniche/energiaNemicoAttaccato.ck) |
| Resolve a shot with a line segment and impact particles | [tiroSegmento.ck](tecniche/tiroSegmento.ck) |
| Manage moving platforms | [piattaformaMobile.ck](tecniche/piattaformaMobile.ck) |
| Play a gameplay demo | [modalitaDemo.ck](tecniche/modalitaDemo.ck) |
| Detect goals and dunks | [rilevareGol.ck](tecniche/rilevareGol.ck) |
| Restore state and respawn at a checkpoint | [checkpoint.ck](tecniche/checkpoint.ck) |
| Rock, paper, scissors matchup rules | [sassoCartaForbici.ck](tecniche/sassoCartaForbici.ck) |
| Remap keyboard controls | [personalizzareControlli.ck](tecniche/personalizzareControlli.ck) |
| One-way scrolling | [scorrimentoUnidirezionale.ck](tecniche/scorrimentoUnidirezionale.ck) |
| Detect a landing on an object | [atterrareSuOggetto.ck](tecniche/atterrareSuOggetto.ck) |
| Detect a hit from below | [urtareDalBasso.ck](tecniche/urtareDalBasso.ck) |
| Apply a smart bomb to visible enemies | [bombaASchermo.ck](tecniche/bombaASchermo.ck) |
| Scrolling one screen at a time | [scorrimentoPerStanze.ck](tecniche/scorrimentoPerStanze.ck) |
| Fall off-screen while the camera remains fixed | [cadutaFuoriSchermo.ck](tecniche/cadutaFuoriSchermo.ck) |
| Carry and drop an object | [raccogliereELasciare.ck](tecniche/raccogliereELasciare.ck) |
| Change projectile shapes | [formeProiettile.ck](tecniche/formeProiettile.ck) |
| Steer a homing projectile | [proiettileGuidato.ck](tecniche/proiettileGuidato.ck) |
| Implement variable-height jumping | [salto.ck](tecniche/salto.ck) |
| Manage high scores | [record.ck](tecniche/record.ck) |
| Manage resource loading, with a loading screen | [schermataCaricamento.ck](tecniche/schermataCaricamento.ck) |
| Glass and other breakable objects | [oggettiFrangibili.ck](tecniche/oggettiFrangibili.ck) |
| Swim in liquids | [nuoto.ck](tecniche/nuoto.ck) |
| Door and key mechanics | [portaEChiave.ck](tecniche/portaEChiave.ck) |
| Get on/off vehicles | [salireEScendereVeicolo.ck](tecniche/salireEScendereVeicolo.ck) |
| Attach objects to limbs | [agganciareOggettoArto.ck](tecniche/agganciareOggettoArto.ck) |
| Vehicle physics in air, on land, and in or on water | [fisicaVeicoli.ck](tecniche/fisicaVeicoli.ck) |
| Movable objects | [oggettiSpostabili.ck](tecniche/oggettiSpostabili.ck) |
| Stairs and similar | [scale.ck](tecniche/scale.ck) |
| Fixed-step game loop and pause | [cicloFissoEPausa.ck](tecniche/cicloFissoEPausa.ck) |
| Climb (eg, on ladders) | [arrampicarsi.ck](tecniche/arrampicarsi.ck) |
| Hang (eg, on edges) | [appendersi.ck](tecniche/appendersi.ck) |
| Glide (eg, on ice) | [scivolare.ck](tecniche/scivolare.ck) |
| Radar system (mini map) | [minimappa.ck](tecniche/minimappa.ck) |

[Source topic list](https://docs.google.com/document/d/1scx1Gzaikml3MhxrUvSc1x2nS9SEJKna/edit)
