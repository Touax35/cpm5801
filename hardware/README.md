# CP/M-5801 sur matériel réel

Ce répertoire contient le schéma KiCad d'une machine réelle capable de faire tourner CP/M-5801. La machine utilise les composants du PC-1500 : le CPU LH5801, le contrôleur d'E/S LH5810 (ou LH5811), de la RAM statique, une horloge à quartz et de la logique 74HC. Elle fonctionne sur 3 piles AA.

État : **version 0.1, non fabriquée, non testée**. Plusieurs broches du LH5801 et du LH5810 n'ont pas pu être lues avec certitude (voir [Broches à vérifier](#broches-à-vérifier)). Chaque doute a un cavalier à souder (JP1 à JP14), qu'on règle après une mesure sur un PC-1500 ou sur le manuel original.

## Fichiers

| Fichier | Contenu |
|---|---|
| `kicad/cpm5801.kicad_pro` | Le projet KiCad (KiCad 7 ou plus récent) |
| `kicad/cpm5801.kicad_sch` | La feuille racine, avec les 5 feuilles ci-dessous |
| `kicad/cpu.kicad_sch` | LH5801, quartz, reset, cavaliers des broches douteuses, port IN0-IN7 |
| `kicad/mem.kicad_sch` | SRAM 128 Ko, ROM de boot, décodage d'adresses, bascule ROM_OFF |
| `kicad/io.kicad_sch` | LH5810, console série, lecteur/perforateur, imprimante, LED disque |
| `kicad/sd.kicad_sch` | Carte microSD en SPI, 3,3 V, adaptation de niveaux |
| `kicad/alim.kicad_sch` | Piles, interrupteur, protection, convertisseur buck-boost 4,73 V |
| `kicad/cpm5801.kicad_sym` | Les symboles du projet (aucune bibliothèque externe n'est nécessaire) |
| `tools/gen_schematic.py` | Le générateur des fichiers ci-dessus |
| `tools/check_pins.py` | Compare les brochages des composants standard à la bibliothèque KiCad |
| `tools/check_netlist.py` | Petit contrôle électrique de la netlist |

Les fichiers `.kicad_sch` sont générés. Pour modifier le schéma, modifiez `tools/gen_schematic.py`, puis :

```bash
python3 hardware/tools/gen_schematic.py
python3 hardware/tools/check_pins.py            # besoin du paquet kicad-symbols
kicad-cli sch export netlist --format kicadxml -o /tmp/net.xml hardware/kicad/cpm5801.kicad_sch
python3 hardware/tools/check_netlist.py /tmp/net.xml
kicad-cli sch export pdf -o cpm5801.pdf hardware/kicad/cpm5801.kicad_sch
```

On peut aussi ouvrir le projet dans KiCad et continuer à la main. Le générateur écrase alors les modifications. Les connexions sont faites par étiquettes globales sur les extrémités des broches : le schéma n'a pas de fils.

## Vue d'ensemble

```
          3 x AA ── SW1 ── Q1 ── TPS63000 ── VCC 4,73 V ── MCP1700 ── 3,3 V (carte SD)
                                                     │
   quartz 2,4576 MHz ── LH5801 (1,2288 MHz) ── bus AD0-AD15, D0-D7, ME0, ME1, R/W
                           │  MI ◄── INT                │
                           │  WAIT ◄── WAIT             ├── SRAM 128 Ko (A16 = ME1)
                           │                            ├── ROM de boot 2 Ko (F800H-FFFFH, ME0)
                           └── φOS ──► LH5810 ◄─────────┤   décodage 74HC688 / 138 / 30 / 10 / 32 / 74
                                        │
             PA : imprimante  PB/PC : console série, auxiliaire, carte microSD (SPI), LED
```

## Mémoire

La machine reprend la carte mémoire de l'émulateur ([docs/reference/machine.md](../docs/reference/machine.md)).

| Espace | Adresses | Contenu |
|---|---|---|
| ME0 | 0000H-FFFFH | 64 Ko de RAM : la mémoire de CP/M |
| ME0 | F800H-FFFFH | Au reset, la ROM de boot couvre cette zone en lecture. Les écritures vont toujours en RAM. |
| ME1 | F000H-F00FH | Le LH5810 (registres F004H-F00FH) |
| ME1 | F010H-F01FH | ROM_OFF : une écriture retire la ROM (F01FH, comme dans l'émulateur) |
| ME1 | Le reste | 64 Ko de RAM, inutilisés par CP/M |

Une seule SRAM de 128 Ko (AS6C1008, brochage du 628128) remplace les HM6116 de 2 Ko du PC-1500. Sa ligne A16 est le signal ME1 du CPU : les 64 premiers Ko sont l'espace ME0, les 64 suivants l'espace ME1.

Le décodage :

- U5 (74HC688) compare AD15-AD8 à F0H et donne /PAGE_F0.
- U6 (74HC138), validé par ME1, /PAGE_F0 et AD7 = 0, décode AD6-AD4 : /Y0 = F000H-F00FH (/IO_PIO), /Y1 = F010H-F01FH (/IO_ROMOFF).
- U7 (74HC30) donne /ROM_CS = ME0 · AD15..AD11 = 1 · ROMEN · lecture.
- U8 (74HC10) donne /RAM_CE1 = NAND(/IO_PIO, /IO_ROMOFF, /ROM_CS) : la RAM se tait quand la ROM ou une E/S répond. U8 donne aussi /RD = NOT R/W pour le /OE de la RAM.
- U9 (74HC32) donne DME0+DME1, ME0+ME1 et l'horloge de ROM_OFF (/IO_ROMOFF + R/W).
- U10 (74HC74) est la bascule ROMEN. /RESET la met à 1. Une écriture en F010H-F01FH (ME1) charge 0 : la ROM disparaît jusqu'au reset suivant.

La validation temporelle de la RAM passe par CE2. Par défaut (JP9 A-C), CE2 = DME0 + DME1 : ce sont les validations « avec temps de précharge » que le LH5810 produit pour la mémoire lente (manuel technique PC-1500, p. 75). /WE est R/W. Si la mesure montre que DME0/DME1 ne conviennent pas, JP9 B-C prend ME0 + ME1 du CPU. Il faut alors vérifier à l'oscilloscope qu'une écriture ne déborde pas sur le changement d'adresse.

La ROM de boot est une EEPROM AT28C64B (8 Ko, seuls les 2 premiers Ko servent : A11 et A12 sont à la masse). On la programme hors carte, avec un programmateur courant. Elle doit contenir `boot.hex`, adapté à la carte SD (voir [Logiciel](#logiciel-à-adapter)).

## Entrées-sorties

Le LH5810 est à la même place que dans le PC-1500 : ME1 F000H-F00FH, AD0-AD3 sur RS0-RS3. Les registres (d'après le pilote LH5810 de MAME et le manuel technique) :

| Adresse | Registre | Rôle |
|---|---|---|
| F004H | RESET | Remise à zéro |
| F005H | U | Série, réception |
| F006H | L | Série, émission |
| F007H | F | Diviseurs FX/FY, sortie série modulée |
| F008H | OPC | Port C (sorties) |
| F009H | G | Attente pour la mémoire lente (bits 6-7) |
| F00AH | MSK | Masque des interruptions |
| F00BH | IF | Drapeaux d'interruption (IRQ, PB7, RD, TD) |
| F00CH | DDA | Direction du port A |
| F00DH | DDB | Direction du port B |
| F00EH | OPA | Port A |
| F00FH | OPB | Port B |

Les ports :

| Bit | Port A | Port B (entrées) | Port C (sorties) |
|---|---|---|---|
| 0 | Imprimante D0 | MISO carte SD | TX console |
| 1 | Imprimante D1 | Détection carte SD | SCK carte SD |
| 2 | Imprimante D2 | BUSY imprimante | MOSI carte SD |
| 3 | Imprimante D3 | RX auxiliaire (lecteur) | /CS carte SD |
| 4 | Imprimante D4 | Libre (J5) | /STROBE imprimante |
| 5 | Imprimante D5 | Libre (J5) | TX auxiliaire (perforateur) |
| 6 | Imprimante D6 | Libre (J5) | LED disque |
| 7 | Imprimante D7 | RX console | /RTS console (CTS du câble) |

Le signal INT du LH5810 va sur l'entrée MI du CPU (vecteur FFF8H-FFF9H). Le signal WAIT du LH5810 va sur WAIT du CPU : le LH5810 ajoute un cycle d'attente à chacun de ses accès. W0 et W1 sont à la masse : pas d'attente pour la RAM.

### Console

La console est une liaison série TTL, 9600 Bd 8N1, vers un câble USB-série de type FTDI (J2 : 1 GND, 2 CTS, 3 VCC non relié, 4 TXD, 5 RXD, 6 RTS). Le câble n'alimente pas la carte. U11 (74HCT14) a des seuils TTL : un câble 3,3 V ou 5 V convient.

L'UART est logicielle. Le quartz de 2,4576 MHz donne une horloge CPU de 1,2288 MHz, soit exactement 128 cycles par bit à 9600 Bd (256 à 4800 Bd). La réception passe par une interruption : U11 inverse la ligne RX, donc le bit de start est un front montant sur PB7. Ce front met le drapeau PB7 de IF à 1, le LH5810 lève INT, et le CPU entre dans la routine MI. Elle lit les 8 bits au milieu de chaque bit, puis range l'octet dans un tampon. CONST et CONIN lisent ce tampon : CP/M ne perd pas de touche pendant un affichage, et Ctrl-S / Ctrl-C fonctionnent. L'émission (CONOUT) est une boucle chronométrée sur PC0, interruptions masquées.

Le PC-1500 utilise un quartz de 2,6 MHz (1,3 MHz). 2,4576 MHz est dans la plage du LH5801 et donne des débits exacts.

Le lecteur et le perforateur (READER, PUNCH) utilisent une deuxième liaison série logicielle sur J3 (PB3, PC5), en scrutation. L'imprimante (LIST) est sur J4 : D0-D7 sur le port A, /STROBE sur PC4, BUSY sur PB2.

## Stockage

De vrais lecteurs 8 pouces ne sont pas réalistes sur piles. La machine utilise une **carte microSD** en mode SPI. Le LH5810 la pilote bit à bit : SCK, MOSI et /CS sur PC1-PC3, MISO sur PB0. U12 (74LVC125 alimenté en 3,3 V, entrées tolérantes 5 V) abaisse les niveaux vers la carte, U13 (74AHCT1G125, seuils TTL) remonte MISO vers 5 V. U14 (MCP1700) fournit le 3,3 V.

Les disques de CP/M sont des zones fixes de la carte. Un bloc SD de 512 octets contient 4 secteurs CP/M de 128 octets, dans l'ordre des fichiers image de l'émulateur. Ainsi une image se copie telle quelle sur la carte, avec `dd` :

| Disque | Format | Premier bloc (LBA) | Blocs |
|---|---|---|---|
| A: | IBM 3740, 77 x 26 x 128 | 0 | 501 |
| B: | IBM 3740 | 1024 | 501 |
| C: | Disque dur 8 Mo, 512 x 128 x 128 | 4096 | 16384 |
| D: | IBM 3740 | 2048 | 501 |

```bash
dd if=a.img of=/dev/sdX bs=512 seek=0    conv=notrunc
dd if=b.img of=/dev/sdX bs=512 seek=1024 conv=notrunc
dd if=d.img of=/dev/sdX bs=512 seek=2048 conv=notrunc
dd if=c.img of=/dev/sdX bs=512 seek=4096 conv=notrunc
```

Le BIOS calcule le bloc : base du disque + (piste x SPT + secteur - 1) / 4. Il garde un tampon de 512 octets (lecture du bloc, puis copie du secteur ; écriture par lecture-modification-écriture). Les paramètres de disque de CP/M ne changent pas : les fichiers `os/diskdefs` et cpmtools restent valables.

Vitesse estimée en SPI logiciel (environ 40 cycles par bit) : 25 à 35 ms par bloc. Un démarrage à chaud (54 secteurs, 14 blocs) prend environ 0,5 s.

## Alimentation

| Élément | Choix |
|---|---|
| Piles | 3 x AA : alcalines 4,8 V neuves à 3,0 V vides, ou NiMH 4,2 à 3,0 V |
| Protection | Q1, P-MOSFET DMG2305UX contre l'inversion des piles (chute < 30 mV) |
| VCC | U15, TPS63000 buck-boost : VCC = 0,5 V x (1 + 845k / 100k) = 4,73 V, quelle que soit la tension des piles |
| 3,3 V | U14, MCP1700-3302E (courant de repos 1,6 µA), pour la carte SD seulement |

4,73 V est dans la plage du LH5801 et du LH5810 (4,0 à 5,0 V, manuel technique) et au-dessus du minimum de l'AT28C64B (4,5 V). Le TPS63000 accepte 1,8 à 5,5 V en entrée : 4 piles alcalines neuves (6,4 V) le détruiraient. Le support doit donc recevoir 3 piles.

Budget estimé (valeurs de fiches techniques, à mesurer) :

| Consommateur | Courant à 4,73 V |
|---|---|
| LH5801 + LH5810 à 1,23 MHz | 5 à 10 mA (le PC-1500 entier, écran compris, consomme 0,13 W) |
| SRAM AS6C1008 (active à chaque cycle) | 3 à 5 mA |
| EEPROM après ROM_OFF (au repos) | < 0,1 mA |
| Logique 74HC/74HCT | < 1 mA |
| Carte microSD au repos / en accès | 0,2 à 2 mA / 30 à 100 mA par pointes |
| LED disque (pendant les accès) | 2,7 mA |
| **Total moyen** | **15 à 25 mA**, soit 70 à 120 mW |

Avec un rendement du convertisseur de 85 % et 3 piles alcalines (environ 9 Wh à faible débit), l'autonomie est d'environ 60 à 90 heures de fonctionnement continu. Avec des NiMH de 2000 mAh (7 Wh), environ 50 à 70 heures.

## Logiciel à adapter

Le BIOS et la ROM de boot actuels parlent aux registres de l'émulateur (`CON_DATA`, `DSK_CMD`...), qui n'existent pas sur cette carte. Il faut, dans une version « matériel » du système :

1. `os/io.inc` : les adresses du LH5810 et les bits des ports (tables ci-dessus).
2. La ROM de boot : initialiser le LH5810 (DDA, DDB, MSK), initialiser la carte SD (CMD0, CMD8, ACMD41, CMD58, CMD16 n'est pas nécessaire pour des blocs de 512 octets), lire les 78 secteurs système de A: (20 blocs) en D800H, sauter en F300H. La logique SD tient dans les 2 Ko de la ROM.
3. Le BIOS : CONST/CONIN/CONOUT par l'UART logicielle et la routine MI (installer le vecteur FFF8H ; le démarrage à froid met aujourd'hui tous les vecteurs FF00H-FFFFH sur la routine d'erreur), LIST/PUNCH/READER sur les ports, READ/WRITE avec le tampon de 512 octets. Le BIOS grossit : il faut vérifier qu'il tient sous FF00H.
4. L'écriture de ROM_OFF ne change pas : une écriture en ME1 F01FH.

Ces changements ne sont pas faits dans cette branche. L'émulateur pourrait aussi recevoir un mode « carte réelle » (LH5810 et carte SD émulés) pour mettre au point ce BIOS avant de fabriquer la carte.

## Broches à vérifier

Les brochages viennent des tables de bornes du manuel technique du PC-1500 (§ 4-3-3 LH5801, § 4-3-4 I/O PC). Les seules copies accessibles sont des OCR très dégradées. Des mesures publiées sur un vrai PC-1500 (dépôt tinue/PC-1600-Ref) confirment PV = 60, PU = 61 et l'ordre R/W, φP, PV, PU, φOS, XL0 le long du boîtier. Dans le schéma, un nom suivi de `?` est incertain.

LH5801 (QFP 80), lu avec une bonne confiance : 1 RESET, 7 OPF, 8 BAK, 9 VCC, 13 VA, 14 VB, 16 MI, 19 DISP, 20-27 H7-H0, 28 OD, 31-38 D0-D7, 39-46 AD0-AD7, 47-48 GND, 49-56 AD8-AD15, 58 R/W, 60 PV, 61 PU, 62 φOS, 63-64 XL0/XL1, 65 WAIT, 66-73 IN7-IN0.

| Broche(s) | Doute | Réglage |
|---|---|---|
| 1 RESET | Polarité : actif haut selon le manuel et le cœur T5801, mais la page du LH5810 parle d'un niveau bas | JP1 (A-C actif haut par défaut) |
| 29 / 30 | ME0 / ME1 : la table TRM donne 29 = ME0, une fiche LH5801 donne l'inverse | JP3, JP4 (A-C : 29 = ME0) |
| 3, 4, 6 | BFO, BFI et BRQ, ordre illisible | JP6, JP7, JP8 : tirage haut, bas ou ouvert |
| 5 VGG | Alimentation de l'écran dans le PC-1500 ; niveau à confirmer | JP5 (VCC ou GND) |
| 10 | VCC ou VGG | Relié à VCC |
| 15 NMI, 11 VM, 12 VDIS, 17 HIN, 18 HA, 59 φP | Noms lus en partie | NMI tirée au niveau bas, les autres non reliées |
| 66-73 | Ordre exact IN0-IN7 | Sans importance : tous tirés bas |
| 74-80 | Illisibles (probablement NC) | Non reliées |

LH5810 (60 broches) : 1-7 PA1-PA7, 60 PA0, 8 GND, 9-16 PB0-PB7, 18-25 PC0-PC7, 33 R/W, 34 ME0, 35 ME1, 38 GND, 39 VCC, 40 DME0, 41 DME1, 42 WAIT, 43 INT, 44 RESET, 45 IRQ, 51 SDO, 52-59 D0-D7.

| Broche(s) | Doute | Réglage |
|---|---|---|
| 26-28 CS0-CS2 | Polarités inconnues. Hypothèse : CS0 actif bas, CS1/CS2 actifs hauts (le PC-1500 décode le LH5811 sur F000H-FFFFH) | JP10 (CS0 = /IO_PIO ou IO_PIO), JP11, JP12 (VCC ou GND) |
| 29-32 RS0-RS3 | Décalage possible d'une broche dans l'OCR | Relié à AD0-AD3 |
| 44 RESET | Polarité | JP13 |
| 17 | GND selon la table, peu lisible | JP14 (pont, à couper si faux) |
| 46-50 | φOS, CL, NC, NC, SDI : lecture incertaine | 46 sur φOS du CPU ; 47 et 50 tirés bas (100k) ; 48-49 non reliées |

Avant de souder un LH5801 ou un LH5810 de récupération, vérifier ces broches sur un scan lisible du manuel technique (pages 104-105 de la version anglaise), ou par continuité sur un PC-1500.

Les brochages des composants standard (74HC, mémoires, régulateurs, support SD) ont été comparés aux symboles de la bibliothèque KiCad par `tools/check_pins.py` : 0 écart.

## Nomenclature

| Réf. | Composant | Rôle |
|---|---|---|
| U1 | Sharp LH5801 | CPU |
| U2 | Sharp LH5810 ou LH5811 | E/S |
| U3 | AS6C1008-55 (ou 628128) | SRAM 128 Ko |
| U4 | AT28C64B | ROM de boot |
| U5 | 74HC688 | Décodage de page F0H |
| U6 | 74HC138 | Décodage E/S |
| U7 | 74HC30 | Sélection ROM |
| U8 | 74HC10 | /RAM_CE1, /RD, inverseur |
| U9 | 74HC32 | DME/ME, horloge ROM_OFF |
| U10 | 74HC74 | Bascule ROMEN |
| U11 | 74HCT14 | Reset, réception série |
| U12 | 74LVC125 | Niveaux vers la carte SD |
| U13 | 74AHCT1G125 | Niveau MISO |
| U14 | MCP1700-3302E | 3,3 V |
| U15 | TPS63000 | Buck-boost 4,73 V |
| Q1 | DMG2305UX | Protection inversion |
| Y1 | Quartz 2,4576 MHz | Horloge |
| L1 | 2,2 µH | Inductance du TPS63000 |
| J1-J6 | Connecteurs | IN0-7, console, auxiliaire, imprimante, extension, microSD |
| JP1-JP14 | Ponts à souder | Réglages des broches douteuses |

## Sources

- Manuel technique du PC-1500 (Sharp, version anglaise), § 2-2 et 4-3 ; consulté par OCR (ManualsLib, manuel de service CE-150, p. 344-345) et par l'OCR de la copie hpcalc.org.
- [tinue/PC-1600-Ref](https://github.com/tinue/PC-1600-Ref) : décodage d'adresses du PC-1500, connecteurs, mesures de PU/PV.
- MAME, `src/devices/machine/lh5810.cpp` : codes des registres du LH5810.
- Le cœur VHDL T5801 : polarités des broches du LH5801.
- Fiches techniques : TPS63000 (Texas Instruments), MCP1700 (Microchip), AS6C1008 (Alliance), AT28C64B (Microchip).
