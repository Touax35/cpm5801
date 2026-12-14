# Sharp PC-1500 : le schéma original sous KiCad

Ce répertoire contient le schéma du Sharp PC-1500, retranscrit sous KiCad à partir des manuels Sharp. Le but est la fidélité au document d'origine : mêmes composants, mêmes valeurs, mêmes noms de signaux et mêmes liaisons. Ce n'est pas une nouvelle conception. Pour la machine CP/M sur piles, voir [`hardware/`](../hardware/README.md).

État : **version 0.1, incomplète**. La carte principale est transcrite, à l'exception de la barrette du LCD LF8082GE (voir [Reste à faire](#reste-à-faire)).

## Fichiers

| Fichier | Contenu | Source |
|---|---|---|
| `kicad/pc1500.kicad_pro` | Le projet (KiCad 7 ou plus récent) | |
| `kicad/pc1500.kicad_sch` | Feuille racine | |
| `kicad/cpu.kicad_sch` | LH5801, résonateur 2,6 MHz, résistances du bus | TRM p. 154 |
| `kicad/io.kicad_sch` | LH5810/LH5811, µPD1990AC, buzzer, entrée ON/BREAK | TRM p. 154 |
| `kicad/mem.kicad_sch` | ROM SC613128F, RAM TC5514P x 2 et HM6116, TC40H139F/138F, portes, reset | TRM p. 154 |
| `kicad/lcd.kicad_sch` | 4 x SC-882G (le LCD reste à ajouter) | TRM p. 154 |
| `kicad/connecteurs.kicad_sch` | Connecteurs 40 et 60 broches, tampons TC50H001F | TRM p. 154, tableaux 4-3-1 et 4-3-2 |
| `kicad/alim.kicad_sch` | Piles, prise adaptateur, module HI-MIC | Service Manual PC-1500A, § 5 |
| `kicad/clavier.kicad_sch` | Matrice 8 x 8 et touche BREAK/ON | Service Manual PC-1500A, § 5 ; TRM 4-4 |
| `kicad/pc1500.kicad_sym` | Les symboles du projet | |
| `tools/gen_pc1500.py` | Le générateur des fichiers ci-dessus | |

Les fichiers `.kicad_sch` sont générés. Pour corriger le schéma, modifiez `tools/gen_pc1500.py`, puis :

```bash
python3 pc1500/tools/gen_pc1500.py
kicad-cli sch export netlist --format kicadxml -o /tmp/pc1500.xml pc1500/kicad/pc1500.kicad_sch
kicad-cli sch export pdf -o pc1500.pdf pc1500/kicad/pc1500.kicad_sch
```

Comme pour `hardware/`, les liaisons sont faites par étiquettes globales sur les extrémités des broches : le schéma n'a pas de fils. Les fonctions de dessin viennent de `hardware/tools/gen_schematic.py`.

## Sources

1. **Technical Reference Manual PC-1500**, section 5-1 « PC-1500 », p. 154 : le schéma complet de la carte principale. Le scan en ligne ([albillo.hpcalc.org](https://albillo.hpcalc.org/publications/SHARP%20Book%20-%20PC-1500%20Technical%20Reference%20Manual.pdf)) a cette page blanche (dépliant non numérisé). La transcription utilise 16 photos de la page imprimée, prises par Lionel.
2. **Technical Reference Manual PC-1500**, même scan : figure 2-2-4 (broches du LH5801), 3-3-3 (broches du LH5810), 3-4-1 (sélection du LH5810), 4-2-3 (circuit de sélection), 4-3-1 et 4-3-2 (connecteurs), 4-4 (matrice du clavier), carte des E/S (registres F000H-F00FH).
3. **Service Manual PC-1500A** (10 pages, manualslib), § 5 « Key & power supply circuit », marqué « Same as PC-1500 ». Sa page 10 (schéma complet du PC-1500A) est trop réduite pour lire les broches ; elle a servi à confirmer l'implantation générale.
4. **MAME**, `src/mame/sharp/pc1500.cpp` : seulement pour recouper l'affectation des ports C et B du LH5810 à l'horloge µPD1990AC, que le schéma montre mais avec des fils difficiles à suivre.

## Repères

Le schéma Sharp n'imprime aucun repère (pas de IC1, R1...). Les repères du projet sont attribués ici :

| Repère | Composant |
|---|---|
| IC1 | LH5801 (CPU) |
| IC2 | LH5810 ou LH5811 (I/O PORT) |
| IC3 | µPD1990AC |
| IC4 | ROM SC613128F (imprimé « SC-613128F » ; le TRM 4-2-3 écrit aussi « CS613128F ») |
| IC5, IC6 | RAM TC5514P (« RAM 1, 2 », bits D0-D3 et D4-D7) |
| IC7 | RAM HM6116 (« RAM 3 ») |
| IC8 | TC40H139F |
| IC9 | TC40H000F (4 portes NON-ET : V2, V3, buzzer, /WEX) |
| IC10 | TC40H138F |
| IC11, IC12 | TC50H001F (reset ; tampons du connecteur 60 broches) |
| IC13-IC16 | DISPLAY CHIP-1 à 4, SC-882G |
| HM1 | Module hybride HI-MIC (MA1066 ou EHM718L70) |
| CN1, CN2 | Connecteurs 40 et 60 broches |
| K1-K65 | Touches |

## Lectures incertaines

Ce qui suit n'a pas pu être lu avec certitude, ou a dû être déduit. Le générateur marque les nets correspondants d'un `?`.

**Carte principale (p. 154)**

- **Valeurs des résistances.** Le schéma imprime « 560Ω », « 100Ω », « 3.3Ω », « 5.6Ω », « 56Ω », alors qu'il écrit « 33KΩ » ailleurs. Des tirages de 560 Ω sur un bus CMOS alimenté par piles sont peu probables : ce sont sans doute des kΩ. Le projet reprend les valeurs telles qu'imprimées.
- **LH5801, BRQ (broche 3)** : le fil part vers la gauche et se perd dans le faisceau. GND est probable, mais rien n'est relié dans le projet (net `BRQ?`).
- **LH5801, /HIN et HA (17, 18)** : un point les relie sur le schéma. Ils sont reliés ici.
- **LH5801, NMI (15)** : relié à GND, par le fil qui rejoint la broche GND du LH5810.
- **LH5801, PΦ, /OPF, BAK** : aucun fil n'en part.
- **Rail des résistances « 560Ω×16 » du bus d'adresses** : le point de jonction tombe entre les rails VB et GND sur les photos. GND est supposé.
- **LH5810, RS0** : le schéma écrit « AD2 » à côté de RS0 et « AD1 » à côté de RS1. Les adresses des registres du TRM (F004H = remise à zéro du diviseur... F00FH = port B) imposent RS0-RS3 = AD0-AD3. C'est ce qui est retenu.
- **LH5810, PΦ (17)** : le fil part vers le bas sans destination lisible (net `IO_PΦ?`).
- **Côté du bus des données du LH5810** : ses lignes D0-D7 rejoignent le bus D0-D7 après les résistances « 470Ω×8 ». Le CPU est seul côté `CD0-CD7`.
- **Buzzer** : la porte 3 du TC40H000F a son entrée 9 tirée au VCC (100Ω) avec deux diodes DAP202. L'une va à PC6. La destination de l'autre diode (`BUZ_D4?`) et de l'entrée 10 (`BUZ_B?`) n'est pas tracée.
- **Sortie de la porte S6·/WEX (broche 11)** : le TRM 4-2-3 dit seulement « To I/O Port ». Elle est reliée ici à W0 du LH5810, seule entrée d'attente libre.
- **Tampon de reset (TC50H001F 9→10)** : sa sortie part aussi « vers µPD1990AC », sans broche lisible (net `PON`). L'alimentation VDD du µPD1990AC est reliée à VGG (l'horloge doit tourner machine éteinte), à vérifier.
- **Alimentation VDD des SC-882G** : VGG supposé. Les RAM et les décodeurs sont bien sur VGG (lu « VGG »).
- **Lignes d'adresse de la ROM** : le schéma ne montre que des fils vers le bus AD. A0-A13 = AD0-AD13 est supposé. Les broches des RAM, elles, portent chacune leur étiquette (le câblage d'adresses est brouillé, c'est voulu par Sharp).
- **Bits d'adresse des SC-882G** : imprimés B1 à B8 (pas de B0). B5 = AD0, B7 = AD6, B8 = AD7, B1 = AD1, B6 = AD5, B4 = AD4, B3 = AD3, B2 = AD2, lus sur les puces 2, 3 et 4 et supposés identiques sur la puce 1.
- **Composants en pointillé** (options non montées : condensateurs de découplage, résistance sur OD, diode et 560Ω près de S37-S40 des SC-882G) : non repris.
- **TC50H001F** : composant peu documenté. Son brochage (16 broches, VDD = 1, VSS = 8, NC = 13 et 16, paires 2-3, 4-5, 6-7, 9-10, 11-12, 14-15) vient du dessin du boîtier au bas de la page 154. Les broches portent leur numéro, pas de nom.

**Alimentation (Service Manual)**

- **D9, D10** : le scan imprime « 1S88L1 x2 » ou approchant. « 1S1588 » est une hypothèse.
- **Limites du module HI-MIC** : les pointillés séparent mal ce qui est dans le module de ce qui est sur la carte. Le projet met à l'extérieur RV 220 kΩ, MA151K et 120 Ω (broches 10-12), la thermistance 154KD (broche 7), RV 250 kΩ (broche 6) et les deux 220 µF 10 V. Le 2SK160 est dessiné dans le même cadre que RV 220 kΩ ; il est laissé dans le module.

## Ce que le manuel règle pour la carte CP/M-5801

La carte de [`hardware/`](../hardware/README.md) avait des broches douteuses. Ce que disent les sources :

| Broche | Résultat | Source |
|---|---|---|
| LH5801 RESET (1) | actif à l'état haut | TRM 2-2-4 |
| LH5801 ME0 / ME1 | **ME0 = 29, ME1 = 30** sur le schéma de la carte. La figure 2-2-4 du TRM dit l'inverse. Le schéma de la carte, qui décrit des machines fabriquées, est retenu, mais une mesure reste souhaitable. | p. 154 contre TRM 2-2-4 |
| LH5801 3, 4, 6 | 3 = BRQ, 4 = BFI, 6 = BFO | TRM 2-2-4 et p. 154 |
| LH5801 VGG | broches 5, 10 et 49 ; VCC = 9 ; GND = 47 | TRM 2-2-4 et p. 154 |
| LH5801 74-76 | NC ; le boîtier n'a que 76 broches numérotées | TRM 2-2-4 |
| LH5801 H0-H7 | le schéma imprime H0 H4 H2 H6 H1 H5 H3 H7 sur 27-20 ; le TRM H0-H7 dans l'ordre | p. 154 contre TRM |
| LH5810 CS0, CS1, /CS2 | sélectionné par CS0 = 1, CS1 = 1, /CS2 = 0 (dans le PC-1500 : CS0 = AD12, CS1 = AD13, /CS2 = Y3) | TRM 3-4-1, p. 154 |
| LH5810 RESET (44) | sortie : elle remet aussi le CPU à zéro (« I/O CPU RESET ») | TRM 3-3-3, p. 154 |

## Reste à faire

- **LCD LF8082GE** : environ 190 broches sur deux barrettes. Chaque broche porte deux étiquettes (nom côté LCD, par exemple « 1a » ou « H4 », et signal côté carte, par exemple « S 7 » d'une puce DP-n, ou « H3 »). Les photos actuelles ne permettent pas de les lire sans erreur. Il faut des gros plans de la barrette, puis une feuille `lcd` complète. D'ici là, les sorties `DPn_Sk` des SC-882G et H0-H7 du CPU restent non reliées.
- Les points marqués `?` ci-dessus.
