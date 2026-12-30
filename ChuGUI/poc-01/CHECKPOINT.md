# POC-01 Linux CLI — 30 dicembre 2026

**Esito preliminare positivo su Linux X11.** Il gate Windows UCRT64 resta PENDING. Nessuna capacità R4 validata. Nessun altro POC eseguito.

## Baseline

- Repository anonimo82/chuck, main f4a332101b9f54c1411ab400189858a3ab482492, branch chugui/poc-01-linux. Materiale originale R1 nel commit 98bc524ccaa5b5ffa870e86052b9c2ddeb410c89. Runner e prova di avvio locali aggiunti nel commit di questo checkpoint.
- SparkyLinux 8.4 x86-64, GCC 14.2.0, CMake 3.31.6, Ninja 1.12.1, Qt dinamico 6.8.2 Core/Gui/Widgets, ChucK CLI locale 1.5.6.0-dev ALSA, API Chugin 10.2. Nessuna installazione o modifica al PATH globale.
- Kit estratto dal piano in una directory temporanea di build. Manifesti controllati. Sorgenti e test ABI R1 invariati. Build Release del solo target ChuGUI_POC con POC_NATIVE_GLFW=OFF. Verificati ELF, librerie dinamiche e caricamento isolato.
- I tre blob ChucK di riferimento corrispondono alla baseline R1. Per i futuri POC-05/06 riesaminare src/app.cpp della copia ChuGL 59e7d2ce, che differisce dalla baseline R1. ChuGL non caricato.

## Riproduzione

Dalla radice del checkout, con src/chuck compilato, una sessione X11 e ALSA disponibili, eseguire `bash ChuGUI/poc-01/linux.sh`. Ogni esecuzione crea una nuova cartella in build/ChuGUI. La CLI in modalità silent verifica solo l'ABI. La seconda CLI usa il ciclo principale in tempo reale, senza suoni o finestre di prova. qpa.ck verifica avvio, ready e avanzamento del ciclo Qt. Il runner controlla anche la chiusura sul thread corretto.

## Evidenze

Log locali del 30 dicembre alle 07:40 UTC in `build/ChuGUI/linux-qlEvMSyO/` (run.log, libraries.log, probe.log, abi.log, qpa.log). Uscita complessiva 0. Un solo modulo rilevato, nessuna libreria irrisolta. Estratto verificato in evidence.txt.

- Primo tentativo linux-h24UaDSY. PocQt non definita malgrado uscita zero di ChucK. In src/host/chuck_main.cpp l'opzione --chugin-path-user: vuota azzera la lista alimentata da --chugin-path. Usare --chugin-path-system con la sola directory del modulo, azzerare packages e user, verificare il probe e i marker. Riesaminare la stessa combinazione in Run-Poc.ps1 prima di Windows.
- Secondo tentativo linux-a0BE1Exh. ABI corretta, dispositivo ALSA indisponibile nella sandbox. Ripetizione completa in sessione locale con X11 e ALSA riuscita.
- Il runner Windows Auto include più prove. Non è stato eseguito. Nessun risultato su Windows, Wayland, miniAudicle, widget, eventi, prestazioni audio o interoperabilità ChuGL. Il successivo POC previsto è 04, previa autorizzazione e mantenendo distinti i risultati per piattaforma.
