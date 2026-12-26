# SoarDeck – bildeguide

[Hjem](../README.md) · [Full oppsettsveiledning](Konfigurasjon-norsk.md) · [English](Walkthrough.md)

[Skjermbildene](images/README.md) er fra X20RS-EU-simulatoren med ETHOS 26.2.1. Telemetrien, historikken og flyloggen er eksempler. Velg måling og enhet for din modell. Etter nytt sensorsøk i ETHOS kan du bruke **Remap** i [Sensor setup](Konfigurasjon-norsk.md#sensor-setup).

## 1. Rent seilfly med bilde

Velg **Model type → Sailplane** og **Units → Metric**. Under **Image source** kan du hente modellbildet fra ETHOS med **Selected model** eller velge en bildefil med **Image file**, slik som i galleriet. Seilflyinstrumentene bruker plassen som ellers er satt av til motorbatteriet.

| Felt | Eksempelkilde | Måling fra |
| --- | --- | --- |
| Altitude | Altitude — m | Integrert barovario, for eksempel ARCHER Plus GR8 |
| VSpeed | VSpeed — m/s | Samme barovario |
| RX voltage | RxBatt — V | Mottakerforsyning |
| RF (RSSI / VFR) | Rx VFR — % | Mottakerens linkmåling |
| TX voltage | TX battery — V | Radioens batterikilde |
| Flight timer from / ETHOS timer | ETHOS timer / Flight timer — s | Valgt radiotimer |
| Flight active switch | Flight | Bryter for appens flygestatus |

Du trenger verken motorbatterisensor, pitot eller GPS til dette oppsettet.
**Show pitot airspeed** og **Show GPS ground speed** er av i bildeeksemplene.
Med en mottaker uten barovario kan **VARI ADV** levere høyde og VSpeed. Velg det sammenhørende kildeparet.
Eldre **VARI-H** er et S.Port-alternativ. Sensor og mottakerport må bruke kompatibel protokoll.

## 2. Multiplex Heron med motorbatteri

Velg **Model type → Motor glider** og velg bildet av Heron under **Image source → Image file**. I galleriet med 16 oppsett viser Heron **92 %** fra **Percent sensor**. For samme visning fyller du inn batteridata, velger **Motor battery → Remaining from → Percent sensor** og setter den målte prosenten som **Battery %** i Sensor setup.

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

Med **Consumed mAh** kan du åpne **Accept battery...** for å se hvorfor SoarDeck stopper godkjenningen. I dette eksemplet har vi med vilje valgt feil celletall. Målt spenning på **12,30 V** delt på **6 celler** gir bare **2,05 V per celle**. Sjekk merkingen på batteriet, kjemi, celletall og spenningskilde før du prøver igjen. [Batterioppsett](Konfigurasjon-norsk.md#konfigurer-motorbatteriet).

![Batterisjekken viser et oppsett for 6S LiPo og en målt spenning på 12,30 V](images/battery-check-detail.png)

### Motor ready og Motor on

Med **Switch + throttle** vises **Motor ready** når motorbryteren er på. Når gassen passerer den
valgte grensen, vises **Motor on**. Det skraverte feltet i **Altitude history** markerer
motorperioden. Her bruker Heron **Smart Fuel** med et 3S LiPo-batteri på 2200 mAh. [Sett opp motorregistrering](Konfigurasjon-norsk.md#motorregistrering-med-bryter-og-gass).

| Motor ready · 0 s motortid | Motor on · 10 s motortid |
| --- | --- |
| ![Motor ready med gassen under grensen](images/motor-ready.png) | ![Motor on med markert motorperiode i høydehistorikken](images/motor-on.png) |

### Se gjennom en flyging

Slå på logging og åpne **Flight log** fra widgetmenyen. Loggen viser flytid og motortid hver for
seg. Høyde- og variografene får med glidefasen etter motorperioden. Velg **Dashboard** for å gå
tilbake til instrumentene. [Sett opp flyloggen](Konfigurasjon-norsk.md#flylogg).

![Flyloggen i SoarDeck viser høyde- og variografer etter en motorgliderflyging](images/flight-log.png)

Heron fløy i **37 sekunder** med **12 sekunder** motortid. **LONGEST GLIDE** viser at den lengste sammenhengende glideflukten varte i **20 sekunder**.

## 3. Bare instrumenter og valgfrie fartssensorer

Velg **Image source → Hidden** for å bruke bildefeltet til instrumentene. Vil du vise fart, velger du sensoren i **Sensor setup** og slår på visningen under **History / extra fields**.

| Valg | Sensor |
| --- | --- |
| Show pitot airspeed | **Pitot airspeed** fra en pitotmåler |
| Show GPS ground speed | **GPS ground speed** fra en GPS-sensor |

Stilen avgjør hvilke målinger det er plass til. GPS måler bakkefart. Pitot måler fart gjennom lufta. SoarDeck beregner ikke stallvarsel, totalenergikompensasjon eller netto løft. Velg **Lowest cell voltage** bare ved målt verdi for svakeste celle.

## 4. Referanse, respons og variolyd

Nullstill høyden på bakken før du bruker **Relative to zero**. I eksemplet er modellen 22 m over startstedet og stiger med 1,8 m/s. **Deck** viser maksimal høyde og snitt under øyeblikksverdiene. **Thermal** gir snittet større plass.

Begynn med **Vario scale ±5 m/s** eller prøv **±1,5 m/s** for små modeller. Under **Advanced settings** justerer du **Display damping** og **Average period**. For lyd oppretter du **Model → Special functions → Play vario** i ETHOS og velger samme VSpeed-sensor og en aktiveringsbryter. [Lydinnstillinger](Konfigurasjon-norsk.md#sett-opp-variopip-i-ethos).

SoarDeck har egne varsler for lavt motorbatteri og lav mottakerspenning. Her får mottakeren 4,4 V mens grensen er 4,5 V. [Sett grensene](Konfigurasjon-norsk.md#alerts).

![Heron på 122 m med RX på 4,4 V og LOW RX VOLTAGE](images/low-rx-voltage.png)

## 5. Alle 16 oppsett

Hver stil viser et rent seilfly til venstre og Heron til høyre. Første rad viser modellbildene. I andre rad er **Image source → Hidden** valgt. Alle de 16 eksemplene viser 22 m over startstedet og en stigning på 1,8 m/s.

### Deck

| Seilfly med bilde | Heron med bilde |
| --- | --- |
| ![Seilfly med bilde i Deck](images/01-deck-sailplane-photo.png) | ![Heron med bilde i Deck](images/02-deck-heron-photo.png) |

| Seilfly, instrumenter | Heron, instrumenter |
| --- | --- |
| ![Seilfly uten bilde i Deck](images/03-deck-sailplane-instruments.png) | ![Heron uten bilde i Deck](images/04-deck-heron-instruments.png) |

### Classic

| Seilfly med bilde | Heron med bilde |
| --- | --- |
| ![Seilfly med bilde i Classic](images/05-classic-sailplane-photo.png) | ![Heron med bilde i Classic](images/06-classic-heron-photo.png) |

| Seilfly, instrumenter | Heron, instrumenter |
| --- | --- |
| ![Seilfly uten bilde i Classic](images/07-classic-sailplane-instruments.png) | ![Heron uten bilde i Classic](images/08-classic-heron-instruments.png) |

### Thermal

| Seilfly med bilde | Heron med bilde |
| --- | --- |
| ![Seilfly med bilde i Thermal](images/09-thermal-sailplane-photo.png) | ![Heron med bilde i Thermal](images/10-thermal-heron-photo.png) |

| Seilfly, instrumenter | Heron, instrumenter |
| --- | --- |
| ![Seilfly uten bilde i Thermal](images/11-thermal-sailplane-instruments.png) | ![Heron uten bilde i Thermal](images/12-thermal-heron-instruments.png) |

### Daylight

Se etter den mørke batterirammen og polen på Heron. Med modellbildet synlig ligger batteriet nederst til venstre. Med **Hidden** flyttes det til høyre under variometeret.

| Seilfly med bilde | Heron med bilde |
| --- | --- |
| ![Seilfly med bilde i Daylight](images/13-daylight-sailplane-photo.png) | ![Heron med bilde i Daylight](images/14-daylight-heron-photo.png) |

| Seilfly, instrumenter | Heron, instrumenter |
| --- | --- |
| ![Seilfly uten bilde i Daylight](images/15-daylight-sailplane-instruments.png) | ![Heron uten bilde i Daylight](images/16-daylight-heron-instruments.png) |

## Sensorreferanser

Se [sensorlenker og alternativer i den engelske guiden](Walkthrough.md#sensor-references) og produktmanualen for kobling, protokoll og elektriske grenser.
