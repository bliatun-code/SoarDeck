# SoarDeck – bildeguide

[Hjem](../README.md) · [Full oppsettsveiledning](Konfigurasjon-norsk.md) · [English](Walkthrough.md)

De 16 oppsettene viser SoarDeck **2026.12-v1** i X20RS-EU-simulatoren med ETHOS **26.2.1**. Sensorverdiene og historikken er eksempler. Velg måling og enhet for din modell. Etter nytt sensorsøk i ETHOS kan du bruke [Remap sensors](Konfigurasjon-norsk.md#sensor-setup).

## 1. Rent seilfly med bilde

Velg **Model type = Sailplane**, **Model image = Selected model**, **Units = Metric**.
Bildet hentes fra valgt ETHOS-modell. Her brukes simulatorens seilflybilde.
Motorbatterifeltet fjernes, og seilflyinstrumentene bruker plassen.

| Felt | Eksempelkilde | Måling fra |
| --- | --- | --- |
| Altitude source | Altitude — m | Integrert barovario, for eksempel ARCHER Plus GR8 |
| VSpeed source | VSpeed — m/s | Samme barovario |
| RX voltage | RxBatt — V | Mottakerforsyning |
| Link / Rx VFR | Rx VFR — % | Mottakerens linkmåling |
| TX voltage | TX battery — V | Radioens batterikilde |
| Flight timer from / ETHOS timer | ETHOS timer / Flight timer — s | Valgt radiotimer |
| Flight active switch | Flight | Bryter for appens flygestatus |

Du trenger verken motorbatterisensor, pitot eller GPS til dette oppsettet.
**Show pitot airspeed** og **Show GPS ground speed** er av i bildeeksemplene.
Med en mottaker uten barovario kan **VARI ADV** levere høyde og VSpeed. Velg det sammenhørende kildeparet.
Eldre **VARI-H** er et S.Port-alternativ. Sensor og mottakerport må bruke kompatibel protokoll.

## 2. Multiplex Heron med motorbatteri

Velg **Model type → Motor glider** og **Model image → Selected model**. Legg inn bildet på modellen i ETHOS. Galleriet viser **92 %** fra **Percent sensor**. For samme visning fyller du inn batteridata, velger **Motor battery → Remaining from → Percent sensor** og setter den målte prosenten som **Percent source**.

Har du LiPo eller LiHV og en strømmåler, kan du prøve **Smart Fuel**, som er standard ved nytt oppsett. Fyll ut feltene for pakken du faktisk bruker.

| Felt | Eksempel | Hva du sjekker |
| --- | --- | --- |
| Chemistry / Cells / Capacity | LiPo / 3 / 2200 mAh | Les av merkingen på batteriet. |
| Pack voltage | VFAS i V | Bruk motorbatteriets spenning. RX-spenningen kan være regulert. |
| Current | Current i A | Mål på samme batteri. |
| Consumed mAh | Consumption i mAh | Velg ESC-teller eller en Consumption-sensor opprettet fra Current i ETHOS. |
| Motor active switch | Motor | Sjekk AV og PÅ før bruk. |

Med motoren av venter du på kontrollen på ti sekunder. En delvis ladet pakke kan vise 60 % fra start selv med null på telleren. Ved gul start velger du **Accept battery... → Confirm** for å stoppe startpipet etter at du har kontrollert faktisk ladetilstand. Rød start kan ikke godkjennes. [Slik reagerer Smart Fuel når telleren kommer tilbake](Konfigurasjon-norsk.md#koble-til-batteriet-igjen).

### Les batterisjekken

Med **Consumed mAh** forklarer **Accept battery...** hva du bør sjekke når SoarDeck stopper godkjenningen. I dette
eksemplet er målt pakkespenning for lav for celletallet som er satt. Sammenlign oppsettet i
dialogen med det faktiske batteriet før du prøver igjen. [Batterioppsett](Konfigurasjon-norsk.md#konfigurer-motorbatteriet).

![Batterisjekken i SoarDeck viser batterioppsett og målt spenning](images/battery-check-detail.png)

### Motor ready og Motor on

Med **Switch + throttle** vises **Motor ready** når motorbryteren er på. Når gassen passerer den
valgte grensen, vises **Motor on**. Det skraverte feltet i **Altitude history** markerer
motorperioden. [Sett opp motorregistrering](Konfigurasjon-norsk.md#motorregistrering-med-bryter-og-gass).

| Bryter på, lav gass | Gass over grensen |
| --- | --- |
| ![Motor ready med gassen under grensen](images/motor-ready.png) | ![Motor on med markert motorperiode i høydehistorikken](images/motor-on.png) |

### Se gjennom en flyging

Slå på logging og åpne **Flight log** fra widgetmenyen. Loggen viser flytid og motortid hver for
seg. Høyde- og variografene får med glidefasen etter motorperioden. Velg **Dashboard** for å gå
tilbake til instrumentene. [Sett opp flyloggen](Konfigurasjon-norsk.md#flylogg).

![Flyloggen i SoarDeck viser høyde- og variografer etter en motorgliderflyging](images/flight-log.png)

Bildene av batterisjekk, motorstatus og logg viser en tidligere SoarDeck-versjon med eksempeltelemetri i X20RS-simulatoren. Dagens flylogg viser også **LONGEST GLIDE**.

## 3. Bare instrumenter og valgfrie fartssensorer

Velg **Model image → Hidden** for å bruke bildefeltet til instrumentene. Vil du vise fart, åpner du **History / extra fields**.

| Valg | Kilde |
| --- | --- |
| Show pitot airspeed | **Pitot airspeed** fra en pitotmåler |
| Show GPS ground speed | **GPS ground speed** fra en GPS-sensor |

Stilen avgjør hvilke målinger det er plass til. GPS måler bakkefart. Pitot måler fart gjennom lufta. SoarDeck beregner ikke stallvarsel, totalenergikompensasjon eller netto løft. Velg **Lowest cell voltage** bare ved målt verdi for svakeste celle.

## 4. Referanse, respons og variolyd

Nullstill høyden på bakken før du bruker **Relative to zero**. I eksemplet er modellen 22 m over startstedet og stiger med 1,8 m/s. **Deck** viser maksimal høyde og snitt under øyeblikksverdiene. **Thermal** gir snittet større plass.

Begynn med **Vario scale ±5 m/s** eller prøv **±1,5 m/s** for små modeller. Under **Advanced settings** justerer du **Display damping** og **Average period**. For lyd oppretter du **Model → Special functions → Play vario** i ETHOS og velger samme VSpeed-kilde og en aktiveringsbryter. [Lydinnstillinger](Konfigurasjon-norsk.md#sett-opp-variopip-i-ethos).

## 5. Alle 16 oppsett

### Deck

| Seilfly med bilde | Heron med bilde |
| --- | --- |
| ![Deck sailplane](images/01-deck-sailplane-photo.png) | ![Deck Heron](images/02-deck-heron-photo.png) |

| Seilfly, instrumenter | Heron, instrumenter |
| --- | --- |
| ![Deck sailplane instruments](images/03-deck-sailplane-instruments.png) | ![Deck Heron instruments](images/04-deck-heron-instruments.png) |

### Classic

| Seilfly med bilde | Heron med bilde |
| --- | --- |
| ![Classic sailplane](images/05-classic-sailplane-photo.png) | ![Classic Heron](images/06-classic-heron-photo.png) |

| Seilfly, instrumenter | Heron, instrumenter |
| --- | --- |
| ![Classic sailplane instruments](images/07-classic-sailplane-instruments.png) | ![Classic Heron instruments](images/08-classic-heron-instruments.png) |

### Thermal

| Seilfly med bilde | Heron med bilde |
| --- | --- |
| ![Thermal sailplane](images/09-thermal-sailplane-photo.png) | ![Thermal Heron](images/10-thermal-heron-photo.png) |

| Seilfly, instrumenter | Heron, instrumenter |
| --- | --- |
| ![Thermal sailplane instruments](images/11-thermal-sailplane-instruments.png) | ![Thermal Heron instruments](images/12-thermal-heron-instruments.png) |

### Daylight

| Seilfly med bilde | Heron med bilde |
| --- | --- |
| ![Daylight sailplane](images/13-daylight-sailplane-photo.png) | ![Daylight Heron](images/14-daylight-heron-photo.png) |

| Seilfly, instrumenter | Heron, instrumenter |
| --- | --- |
| ![Daylight sailplane instruments](images/15-daylight-sailplane-instruments.png) | ![Daylight Heron instruments](images/16-daylight-heron-instruments.png) |

## Sensorreferanser

Se [sensorlenker og alternativer i den engelske guiden](Walkthrough.md#sensor-references) og produktmanualen for kobling, protokoll og elektriske grenser.
