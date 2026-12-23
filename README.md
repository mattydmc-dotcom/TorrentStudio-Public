# Torrent Studio 0.1 — Deep Ocean

Client BitTorrent originale, italiano, Python 3.12 / libtorrent / Qt Quick. Prototipo in collaudo, non una release stabile.

## Avvio
Scaricare il candidato Windows x64 dalla sezione Actions dopo una build verde. Estrarre **tutta** la cartella in una destinazione scrivibile e avviare TorrentStudio.exe. Nessuna installazione; la cartella contiene i download e le sessioni. Chiudere prima di spostarla. Usare solo contenuti autorizzati.

Da sorgente: installare requirements.txt, ottenere Jost e OFL dalla procedura CI e avviare python main.py. Test: python -m unittest discover -s tests -v (richiede loopback TCP consentito). La CI verifica anche startup QML ed eseguibile impacchettato.

## Stato 0.1
Torrent, magnet, drag/drop, pausa/ripresa, avanzamento, velocità, ETA, filtri, ricerca, ripristino sessioni, rimozione senza cancellare i dati, limiti di velocità della sessione. Design originale C Deep Ocean; etichette, selezione singoli file, tema chiaro, integrazione Windows, icona nativa e impostazioni persistenti sono ancora da sviluppare. Fedeltà visiva da collaudare su Windows. Licenze: THIRD_PARTY.md.

Il protocollo P2P condivide l'indirizzo IP con gli altri partecipanti; non è uno strumento anonimo. Non è prevista telemetria applicativa.
