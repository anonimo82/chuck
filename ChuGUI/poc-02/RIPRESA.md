# Ripresa del 30 dicembre 2026

Branch locale chugui/poc-02-linux, dopo POC-01 e POC-04 Linux. L'utente ha autorizzato POC-02 Linux in blocco unico. Leggere AGENTS.md principale, ChuGUI/AGENTS.md e README.md locale. Materiale POC-02 ancora senza commit. Preservare AGENTS.md principale e build/ preesistenti.

Preparazione eseguita in build/ChuGUI/poc02-linux-lDvEYYm5, vedere preparation.log. CTest queue_contract superato 1/1, QUEUE_CONTRACT_OK count=1000000. PipeWire disponibile a 48 kHz. capture.py predisposto ma da provare. Nessuna baseline acquisita.

Ripartire dalla verifica di capture.py e dalla prima baseline nella directory di build con python3 "$percorso_assoluto_poc02/capture.py" baseline 1. Registrare solo le uscite ChucK direttamente via PipeWire. Preparare stress Qt isolato, verificare thread principale, dialogo non modale, eventi verso VM, saturazione e tempi di risposta. Tre coppie baseline/GUI di 40 s, analisi dei 30 s dal secondo 5. Documentare interruzioni, contatori PipeWire e limiti della misura software. Concordare soglie prima di certificare. Windows UCRT64 resta da verificare. Nessun avvio POC-03, modifica core, ChuGL o The Great Project, push o PR.
