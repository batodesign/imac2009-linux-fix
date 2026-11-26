# imac2009-linux-fix

Driver `radeon` corretto per **iMac 27" fine 2009 (iMac11,1)** con ATI Mobility Radeon HD 4850, su Linux.
*English below.*

> **Sperimentale.** Provato su un solo iMac11,1, con Linux Mint 22.3 e il kernel 7.3.4. Usalo a tuo rischio.

**Scarica:** l'ultima versione pronta è nella pagina [Releases](../../releases/latest).

Con questo driver, sul mio iMac funzionano:

- lo schermo interno 2560×1440 con accelerazione, senza `nomodeset`;
- la Mini DisplayPort, anche con adattatore verso VGA (proiettore);
- sospensione e risveglio.

Il lavoro si appoggia sulla correzione ufficiale per l'iMac11,1 scritta da **Gilles Risch** ed entrata nel kernel 7.3 ("drm/radeon: fix internal display on iMac11,1"). Senza quella, niente di tutto questo funzionerebbe.

---

## Come ci sono arrivato

**Ottobre 2026.** Mi regalano un iMac 27" del 2009. Cancello macOS e installo Linux Mint 22.3. Si avvia solo con `nomodeset`: niente accelerazione grafica e nessuna uscita esterna, quindi il proiettore, che è il motivo per cui volevo questa macchina, non riceve immagine. Con il driver vero lo schermo resta nero, anche se per il sistema pannello e retroilluminazione sono accesi.

**Avvio in modalità BIOS.** Avviando in modalità BIOS invece che EFI il pannello si accende, ma appena parte il driver compaiono righe orizzontali.

**Alla ricerca della versione che lo ha rotto.** Provo sistemi live di diverse età, sempre in modalità BIOS dal secondo disco interno:

| Sistema | Kernel | Risultato |
|---|---|---|
| Ubuntu 12.04.4 | 3.11 | funziona |
| Ubuntu 14.04.1 | 3.13 | funziona |
| Ubuntu 14.04.2 | 3.16 | righe |
| Ubuntu 16.04.1 | 4.4 | righe |
| Ubuntu 18.04.1 | 4.15 | righe |
| Linux Mint 21.3 | 5.15 | righe |

Il driver un tempo funzionava, e si è rotto fra il 3.13 e il 3.16.

**La correzione ufficiale.** Trovo la patch di Gilles Risch per l'iMac11,1, entrata nel kernel 7.3: il pannello interno è collegato al secondo canale del trasmettitore, non al primo. Installo il kernel 7.3.4 dal repository Zabbly. Lo schermo funziona... una volta. Negli avvii successivi torna nero.

**macOS come riferimento.** Reinstallo macOS High Sierra sul secondo SSD. Lì schermo, adattatore e proiettore funzionano sempre, quindi l'hardware è sano. Da macOS estraggo il registro hardware (`ioreg`) e il BIOS della scheda video, e confronto la loro mappa con quella di Linux:

- la "personalità" del framebuffer Apple è **Quail**;
- le linee di rilevamento (HPD3 per il pannello, HPD2 per la Mini DisplayPort) e i canali dati (0x93 e 0x92) coincidono nei due sistemi;
- il pannello è DisplayPort 1.1, lavora a 4 linee da 2,7 Gbit/s, con tensione e pre-enfasi al minimo, e macOS usa una sequenza di accensione con attese di 200 ms.

**Le modifiche al driver.** Aggiungo l'attesa prima dell'accordo con il pannello, l'accensione del pannello tramite la tabella ATOM e i tentativi ripetuti. Leggendo i registri vedo che l'accordo riesce sempre, ma in alcuni avvii lo schermo resta nero lo stesso. Il colpevole è la **schermata di caricamento grafica** (`splash`): con quella l'interfaccia grafica si blocca. Senza `splash` l'avvio va a buon fine ogni volta, anche a freddo.

**Il proiettore.** La Mini DisplayPort risultava sempre scollegata, anche con l'adattatore inserito. La causa: la RV770 è una scheda DCE3 ma non DCE3.2, e il driver accendeva il rilevamento dell'inserimento (`DC_HPDx_EN`) solo dalle DCE3.2 in poi. Lo accendo anche su questo iMac, e il proiettore si accende al primo colpo.

**Il resto.** Con il kernel nuovo il controllo ventole `mbpfan` 2.4 non trova più le ventole: serve la 2.5. E l'Ethernet, che prima non riceveva niente, con il 7.3.4 funziona.

---

## Le modifiche

Tutte attive **solo** su iMac11,1 e regolabili da riga di avvio (`radeon.<opzione>=<valore>`):

| Opzione | Predefinito | Cosa fa |
|---|---|---|
| `imac_hpd_en` | 1 | Accende il rilevamento dell'inserimento sulla Mini DisplayPort. |
| `imac_edp_pwr` | 1 | Accende il pannello interno tramite la tabella ATOM, come sulle schede DCE4. |
| `imac_edp_delay` | 200 | Millisecondi di attesa prima dell'accordo con il pannello. |
| `imac_dp_retries` | 6 | Tentativi di accordo (link training) prima di arrendersi. |
| `imac_dp_detect` | 1 | Interroga la Mini DisplayPort anche senza segnale di inserimento. |

In più il driver manda `DP_VIDEO_OFF` allo spegnimento dello schermo. Il codice è in `patches/`.

---

## Installazione (Linux Mint 22.x / Ubuntu 24.04)

Tutti i comandi vanno nel Terminale. Parti da un sistema che si avvia con `nomodeset`.

**1. Kernel 7.3 dal repository Zabbly.**

```
sudo mkdir -p /etc/apt/keyrings
sudo curl -fsSL https://pkgs.zabbly.com/key.asc -o /etc/apt/keyrings/zabbly.asc
gpg --show-keys --fingerprint /etc/apt/keyrings/zabbly.asc
```

L'impronta deve essere `4EFC 5906 96CB 15B8 7C73 A3AD 82CC 8797 C838 DCFD`. Poi:

```
printf 'Enabled: yes\nTypes: deb\nURIs: https://pkgs.zabbly.com/kernel/stable\nSuites: noble\nComponents: main\nArchitectures: amd64\nSigned-By: /etc/apt/keyrings/zabbly.asc\n' | sudo tee /etc/apt/sources.list.d/zabbly-kernel-stable.sources
sudo apt update && sudo apt install linux-zabbly
```

Controlla con `ls /boot/vmlinuz-*` quale versione 7.3.x si è installata.

**2. Scarica e installa il driver.** Scarica il pacchetto dalla pagina [Releases](../../releases/latest), oppure:

```
git clone https://github.com/batodesign/imac2009-linux-fix.git
cd imac2009-linux-fix
sudo bash installa.sh 7.3.4-zabbly+
```

Sostituisci `7.3.4-zabbly+` con la tua versione. Alla fine deve comparire "Opzioni iMac: 5".

**3. Blocca il kernel**, perché il driver è compilato per quella versione:

```
sudo apt-mark hold linux-zabbly linux-image-7.3.4-zabbly+ linux-headers-7.3.4-zabbly+
```

**4. Togli `nomodeset` e `splash`.** In `/etc/default/grub`, nella riga `GRUB_CMDLINE_LINUX_DEFAULT`, cancella `nomodeset`, `quiet` e `splash`, poi:

```
sudo update-grub
```

Riavvia. Durante l'avvio vedrai scorrere le scritte del sistema: è normale ed è voluto.

**5. Ventole.** Installa mbpfan 2.5 o successivo:

```
wget -qO mbpfan.tgz https://github.com/linux-on-mac/mbpfan/archive/refs/heads/master.tar.gz
tar xzf mbpfan.tgz && cd mbpfan-master && make
sudo install -m 755 bin/mbpfan /usr/sbin/mbpfan && sudo apt-mark hold mbpfan
sudo systemctl restart mbpfan
```

**6. Proiettore o monitor esterno.** Se la barra del pannello Xfce finisce sullo schermo esterno:

```
xfconf-query -c xfce4-panel -p /panels/panel-1/output-name -n -t string -s eDP; xfce4-panel -r
```

### Se qualcosa va storto

- **Schermo nero all'avvio:** avvia una chiavetta di Linux Mint in "compatibility mode", monta il disco e rimetti `nomodeset` in `/etc/default/grub`, oppure rimuovi il driver con `sudo bash installa.sh togli 7.3.4-zabbly+`.
- **Kernel aggiornato per errore:** il driver va ricompilato per la nuova versione con `installa.sh`.
- **Avvio di macOS:** per scegliere il sistema tieni premuto **alt** all'accensione.

### Problemi noti

- Provato su un solo iMac11,1.
- La presa cuffie del mio iMac ha il sensore guasto, in Linux come in macOS: non dipende dal driver.

---

## Sostieni il progetto

Se ti è stato utile, puoi offrirmi un caffè con PayPal: <https://paypal.me/danielebatocchioni>

## Licenza

GPL-2.0, come il kernel Linux da cui deriva il codice. Vedi `LICENSE`.

---

# English

Patched `radeon` driver for the **late-2009 27" iMac (iMac11,1)**, ATI Mobility Radeon HD 4850.

> **Experimental.** Tested on a single iMac11,1, Linux Mint 22.3, kernel 7.3.4. Use at your own risk.

**Download:** the latest ready-made package is on the [Releases](../../releases/latest) page.

On my iMac it gives an accelerated internal 2560×1440 panel without `nomodeset`, a working Mini DisplayPort (also with a VGA adapter) and working suspend/resume. It builds on **Gilles Risch**'s upstream fix "drm/radeon: fix internal display on iMac11,1" (Linux 7.3).

**What I found.** Old live systems in BIOS mode showed the driver worked up to kernel 3.13 and broke by 3.16. With kernel 7.3.4 the panel came up only sometimes. A fresh macOS High Sierra install proved the hardware fine; its `ioreg` and video BIOS showed the same HPD/AUX wiring as Linux (framebuffer personality "Quail"), a DP 1.1 panel at 4 lanes × 2.7 Gbps with minimum swing/pre-emphasis, and a 200 ms power sequence. Link training then always succeeded, but some boots stayed black: the culprit was the Plymouth **splash**, and booting without it fixed it. The Mini DisplayPort never saw anything because RV770 is DCE3 but not DCE3.2, so `r600_hpd_init()` never set `DC_HPDx_EN`; enabling it on iMac11,1 made the projector work.

**Install:** kernel 7.3.x (e.g. Zabbly), `sudo bash installa.sh <kernel-version>`, hold the kernel packages, remove `nomodeset`, `quiet` and `splash` from GRUB, use mbpfan ≥ 2.5. Remove with `sudo bash installa.sh togli <kernel-version>`. Module options are in the table above; the code is in `patches/`.

If it helped you: <https://paypal.me/danielebatocchioni>

License: GPL-2.0.
