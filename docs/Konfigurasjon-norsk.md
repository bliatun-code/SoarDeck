# Konfigurere SoarDeck

**SoarDeck 2026.12-v3** · Suite **26.12.3** · [Bildeguide](Bildeguide-norsk.md)

[English](Configuration.md) · [Oversikt og installasjon](../README.md)

## Etter oppdatering

Lagrede metoder og kilder beholdes. Kontroller målingene i Configure, særlig hvis kilder byttet plass ved en tidligere oppgradering. Ta kopi av modellen og **hele `/scripts/`** før oppdatering, inkludert løse innstillings- og tellerfiler. Smart Fuel, blanke batterifelt, egne startvarsler og nye startvalg kan lagres i et format eldre versjoner ikke leser. Et uendret oppsett kan fortsatt leses av 2026.12-v2. Endrer du **RX voltage limit** eller slår av **Low RX voltage alert**, brukes et nyere format. Da viser 2026.12-v2 en feilmelding om innstillingene og lar oppsettet ligge urørt. Ved tilbakeføring må du gjenopprette modell og skript fra samme kopi. Se [Kopi av oppsettet](#kopi-av-oppsettet).

## Velg modell og visning

Åpne **Configure widget → Model** og velg **Sailplane** eller **Motor glider**. Motor glider legger til motorbatteriet. De andre valgene ligger under **Appearance**.

- **Display style** gir Deck med øyeblikksverdier, maksimal høyde og tidsveid snitt, Classic med runde instrumenter, Thermal med større snitt og historikk og Daylight med lys bakgrunn.
- **Image source** gir Selected model for ETHOS-bildet, Image file for egen fil og Hidden for ren instrumentvisning.
- **Units** gir Metric (m, m/s og km/t) og Imperial (ft, ft/min og mph).

På motorseilfly viser **Classic**, **Thermal** og **Daylight** hele batterirammen også på mindre skjermer. **Daylight** bruker en mørkere ramme og pol mot den lyse bakgrunnen. **Deck** har en liggende indikator. [Se Daylight med og uten modellbilde](Bildeguide-norsk.md#daylight).

Bildet kan være en BMP-fil fra Image manager i FrSky Suite eller en vanlig
**8-bit RGB/RGBA PNG**, gjerne med gjennomsiktig bakgrunn. Bildet kan ha høyst
**160 000 piksler**, bredde 800 og høyde 480. Velg **480 × 320** eller **480 × 272** under
**Output size** i Image manager. Størrelsen **800 × 480**, som kan være merket Recommended der,
overskrider pikselgrensen, og bildefeltet viser da «Image too large: max 160k pixels».
Et bilde på 320 × 180 passer godt. Et større bilde blir ikke skarpere. Vil du beholde et
bilde på 800 × 480 som modellbilde i ETHOS, lagrer du en mindre kopi og velger den med
**Image source = Image file**. Sideforholdet beholdes. Velg Hidden for ren instrumentering.
For **Image file** kopierer du bildet til `/bitmaps/models/` på radioen og velger det i feltet
**Image file**. Modellbilder følger ikke med i widgetens ZIP-fil.

## Bruk et fullskjermsfelt

Widgetfeltet må ha samme bredde og høyde som radioens faktiske LCD. Også en mindre LCD med et like stort widgetfelt er fullskjerm. Et delt felt viser
**Full screen required** og fjerner det gamle instrumentbildet. Velg fullskjerm igjen for å få
instrumentene automatisk tilbake. Hvis LCD-målene mangler eller er ugyldige, vises
**Screen size unavailable** mens appen prøver på nytt med avgrenset hyppighet. Telemetriberegning,
batterigodkjenning, tidtakere, historikk og varsler fortsetter i disse informasjonstilstandene.

## Advanced settings

**Configure widget** åpner med de vanlige innstillingene. Slå på **Advanced settings** øverst og åpne Configure på nytt for å se finjusteringer som demping, tidsavbrudd og grenser for motor og logg. Skjulte felt beholder verdien og virker som før. Bryteren går tilbake til OFF etter omstart. Felt merket **(Advanced settings)** nedenfor vises bare når den er på.

## Sensor setup

Her velger du alle telemetrisensorene, én gang. Søk først etter sensorer i **ETHOS → Telemetry**, og velg modelltype. Brytere, gass, metoder og grenser blir stående ved funksjonen de hører til.

<table>
<tr><td><img src="images/soardeck-setup-sensors.png" alt="Høyde, vertikalfart, fart, mottakerspenning og pakkespenning i Sensor setup"><br><b>Flygemålinger og mottaker</b></td><td><img src="images/soardeck-setup-sensors-more.png" alt="Strøm, forbruk, cellespenning og senderspenning i Sensor setup"><br><b>Motorbatteri og sender</b></td></tr>
</table>

| Felt, i menyrekkefølge | Måling og bruk |
| --- | --- |
| Altitude | Levende høydemåling i **m** eller **ft**. |
| VSpeed | Målt vertikalfart, normalt i **m/s**, fra samme barometer. Grått med **Derive vario from alt**. |
| Pitot airspeed | Fart fra en pitotmåler. Vises med **Show pitot airspeed**. |
| GPS ground speed | Fart fra en GPS-sensor. Vises med **Show GPS ground speed**. |
| RX voltage | Mottakerforsyning i **V**. Overvåkes også av **Low RX voltage alert**. |
| RF (RSSI / VFR) | Mottakerens link som RSSI i **dB** eller VFR i **%**. |
| Pack voltage | Motorseilfly. Hele motorbatteriets spenning i **V**. |
| Current | Motorseilfly. Strøm fra samme batteri i **A**. |
| Consumed mAh | Til **Smart Fuel** og **Consumed mAh**. Forbruk fra samme batteri. |
| Battery % | Til **Percent sensor**. Gjenværende lading fra 0 til 100 %. |
| Lowest cell voltage | Motorseilfly. Målt verdi for den svakeste cellen. |
| TX voltage | Senderbatteriet. Radioens egen batterikilde er valgt fra start. |
| All source types (Advanced settings) | Åpner den vanlige kildelisten for alle feltene, for eksempel for en Lua-kilde eller en analog inngang. Gjelder når Configure åpnes på nytt. |

En sensor du velger selv, lagres med en gang. Velg **---** for å fjerne en kobling. Grå felt hører til en annen metode eller modelltype og beholder sensoren. Nullstill høyden på bakken etter bytte av høydesensor. Ny batterisensor gir ny batterikontroll. Mangler mAh, oppretter du en **Consumption**-sensor fra riktig strømsensor i ETHOS og søker på nytt.

På ETHOS 1.6.8 har siden vanlige kildefelt. Velg hver sensor selv. **Suggest** og **Remap** krever ETHOS 26.2.

### Kontroller sensorene i bruk

Linjen under **Find sensors** kontrollerer koblingene som er i bruk når skjemaet åpnes. **Check 2 | RX voltage - missing** betyr at to felt må sjekkes, og navngir det første. **No missing sensors.** betyr at ingenting ble funnet.

| Melding | Hva du gjør |
| --- | --- |
| missing | Et felt i bruk mangler sensor. Velg en. |
| unavailable | Sensoren står ikke lenger i ETHOS-listen, og feltet viser **---**. Velg på nytt eller bruk **Remap**. |
| offline / stale | Sensoren sender ikke, eller målingen er eldre enn tre sekunder. Slå på modellen og åpne skjemaet på nytt. |
| wrong unit / telemetry required | Kilden passer ikke til feltet eller batterimetoden. Velg en annen sensor. |

### Suggest på en ny modell

**Suggest** fyller tomme felt. En sensor som fortsatt står i ETHOS-listen, blir aldri byttet ut, selv om den er frakoblet. I eksemplet foreslår SoarDeck åtte sensorer. Både RSSI og VFR passer til **RF**, så den velger du selv. Navn og antall treff avhenger av modellen din, og felt du ikke bruker, kan stå tomme.

<table>
<tr><td><img src="images/sensor-setup-menu.png" alt="Sensor setup under Model"><br><b>1. Åpne Sensor setup</b></td><td><img src="images/sensor-setup-scan.png" alt="Åtte sensorer foreslått, RF må velges"><br><b>2. Trykk Suggest og kontroller navnene</b></td></tr>
<tr><td><img src="images/sensor-setup-choices.png" alt="Valg mellom RSSI 2.4G og VFR 2.4G for RF"><br><b>3. Velg RF. Den lagres med en gang</b></td><td><img src="images/sensor-setup-confirm.png" alt="Spørsmål om å lagre åtte foreslåtte sensorer"><br><b>4. Apply... → Use suggestions</b></td></tr>
</table>

Forslagene vises i feltene med en gang, men **lagres ikke før du bekrefter**. Se etter at **Altitude** og **VSpeed** kommer fra samme barometer. Er et treff feil, velger du en annen sensor i feltet først. **Clear** fjerner forslagene. Se etter **Suggestions saved.**

### Remap etter nytt sensorsøk

**Remap** ser også på eksisterende koblinger. Slå på modellen først. Sensorer som er borte, blir erstattet, og to sensorer kan bytte plass i samme operasjon.

![Remap med to erstatninger som venter på Apply](images/sensor-remap.png)

Her er to gamle sensorer borte, og **Remap** har funnet erstatningene. Kontroller navnene, velg **Apply...** og se over antallet. **Apply changes** lagrer, og **Cancel** lar de lagrede valgene stå. Se etter **Sensor links updated.** Batterimetoden beholdes.

Kontroller brytere og gass for seg etter et nytt sensorsøk. [Skjermbildene](images/README.md) er fra X20RS-EU-simulatoren med ETHOS 26.2.1.

## Velg høyde og VSpeed

Oppdag mottaker/sensorer i ETHOS-telemetri først. Velg etter faktisk måling, ikke bare et kjent navn.
En mottaker med integrert barovario eller et kompatibelt løst variometer kan gi høyde og vertikalfart.
Har du flere barometre, velg et sammenhørende høyde-/VSpeed-par.

1. Sett **Altitude** i [Sensor setup](#sensor-setup) til en levende høydemåling i meter eller fot.
2. Sett **VSpeed** til målt vertikalfart, normalt i m/s.
3. Velg **Altitude reference → Relative to zero** under **Altitude / vario**, og bruk
   **Zero altitude → Zero...** på bakken. Gjenta ved starten av hver flyøkt.
4. La **Derive vario from alt** være av når en ordentlig VSpeed-kilde finnes.

Relativ modus viser `ALT REL` fra nullpunktet. Dette er ikke terrengfølgende AGL.
**Sensor altitude** viser kildens høyde uendret. Referansen avhenger av sensoren og ETHOS-oppsettet.
Appen etablerer ikke QNH eller høyde over havet. Nullstilling sperres under aktiv flyging, med motoren
i gang, eller når en valgt fly-/motorbryter har ukjent tilstand.

I **Relative to zero** starter **Zero altitude** også maksimal høyde, høydegevinst, snitt og historikk
på nytt fra nullpunktet. Fly-/motortid og batteriforbruk beholdes. I **Sensor altitude** lagres bare et
nullpunkt for senere relativ visning. Høyden, statistikken og historikken i sensorvisningen beholdes.

Bytte av **Altitude**-sensoren sletter det lagrede relative nullpunktet og starter høydestatistikk,
snitt og historikk på nytt. Nullstill den nye kilden på bakken før du bruker relativ høyde.
Bytte av **Altitude reference** starter også denne statistikken, snittet og historikken på nytt,
men beholder det relative nullpunktet. Begge endringer beholder fly-/motortid og batteriforbruk.

**Derive vario from alt** er en visuell reserve når bare høyde finnes. Den beregner endring mellom
gyldige høydemålinger og merker verdien som beregnet. Oppløsning og oppdateringstakt påvirker resultatet.
Den oppretter ingen beregnet VSpeed-kilde for native lyd. Vanlig barometrisk vertikalfart er verken
totalenergikompensert vario eller netto løft.

## Respons og historikk

Begynn med **Vario scale ±5 m/s**, **Display damping Normal (1.5 s)** og **Average period 20 seconds**.
Prøv **±1,5 m/s** for små modeller eller svak termikk. Du kan også velge ±2,5 og ±10 m/s. Lagret skala beholdes ved oppdatering. Dempingen gjelder bare visningen. Velg 5, 10, 20 eller 30 sekunder for gjennomsnittet. **Display damping**, **Average period** og **Data timeout** ligger under **Advanced settings**.

**History plot** velger høyde eller vario. **History window** velger 30/60 sekunder eller 2/5 minutter.
Motorkjøring markeres separat. Kurven viser utvikling, ikke termikkens posisjon. Manglende data bryter
historikk og snitt, slik at kurven ikke forbinder målinger over et telemetriavbrudd.

**Data timeout** er normalt 3 sekunder og tilpasses sensorens faktiske oppdateringstakt. Ugyldige/gamle
kilder gir streker eller utilgjengeligstatus. Instrumentene flytter seg ikke. Selv med Imperial visning
angis **Vario scale** i m/s og **Height limit** i meter, slik feltene er merket.

Tidsgrensen bruker telemetrisensorens alder. En Lua-kilde eller beregnet kilde må selv melde manglende
måledata. SoarDeck kan ikke alderskontrollere et siste tall som kilden bare holder uendret.

## Sett opp variopip i ETHOS

SoarDeck bruker ETHOS sin innebygde variolyd. Appen lager ikke kontinuerlig variolyd selv.

1. Gå til **Model → Special functions** i ETHOS og legg til **Play vario**.
2. Velg **samme native VSpeed-kilde** som i SoarDeck.
3. Sett **State → Enable**, og velg en **fysisk aktiveringsbryter** under **Active condition**,
   slik at du kan slå lyden på og av.
4. Still **Range** og **Center** i funksjonen. Velg stille senterområde om ønskelig.
5. Under **System → General → Vario** stiller du volum, tonehøyde ved null/maks og repetisjon.

Stiging gir pip med stigende tonehøyde. Synk gir sammenhengende tone med fallende tonehøyde.
Lyden er uavhengig av hvilken widget som vises. En `ETHOS`-indikasjon i SoarDeck beskriver lydopplegget.
Den måler ikke om lyden faktisk er på. Synthetic preview slår ikke av en separat aktivert native vario.
Se [ETHOS Play vario](https://ethos-doc.frsky-rc.com/model-setup/special-functions/) og
[varioinnstillinger](https://ethos-doc.frsky-rc.com/system-setup/general/).

## Legg til relevante ekstrafelt

Velg **RX voltage**, **TX voltage** og **RF (RSSI / VFR)** i [Sensor setup](#sensor-setup). Bruk mottakerens aktuelle
linkmåling. Enheten skiller prosent fra dB. RX-spenning er mottakerens/BEC-ens forsyning og er ikke
motorbatteriets ladetilstand. [Low RX voltage alert](#alerts) overvåker den.

Velg **Pitot airspeed** eller **GPS ground speed** i Sensor setup, og slå på **Show pitot airspeed** eller
**Show GPS ground speed** under **History / extra fields**. Bruk en ekte pitotmåler til flygefart. GPS-bakkefart er ikke IAS og kan ikke gi stallindikasjon. Verken pitot eller GPS trengs
for grunnvisningen med høyde og vario.

## Konfigurer motorbatteriet

Velg **Model type → Motor glider**. Under **Motor battery** fyller du ut **Chemistry**, **Cells** og **Capacity** for batteriet i modellen. På nye oppsett står feltene tomme. **SETUP BATTERY** vises til alle tre er fylt ut. Velg sensorene for pakken i [Sensor setup](#sensor-setup). Bruk spenning målt direkte på pakken. RX-spenningen kan være regulert.

| Remaining from | Kilder og batteri | Hva som vises |
| --- | --- | --- |
| Smart Fuel (standard på nye oppsett) | LiPo eller LiHV, Pack voltage, Current og Consumed mAh fra samme pakke | Laveste startanslag, deretter trekkes målt forbruk fra |
| Consumed mAh | Pack voltage, Current og Consumed mAh | Kapasitet minus kontrollert tellerverdi |
| Percent sensor | Battery % fra 0 til 100 % | Prosenten fra sensoren |
| Voltage estimate | Pack voltage | Omtrentlig ladenivå fra spenningen |

Velg **Lowest cell voltage** bare ved faktisk cellemåling. Pakkespenning delt på celletall gir gjennomsnittet.

### Smart Fuel

Slå av og avvæpne motoren. **CHECKING PACK** teller ned i **10 sammenhengende sekunder** med lav strøm og høyst **0,20 V** variasjon for hele pakken. Kontrollen virker også når flytiden går og høyden mangler. **MOTOR ARMED**, **HIGH CURRENT** eller **VOLT UNSTABLE** viser hva som avbrøt kontrollen.

SoarDeck sammenligner anslaget fra hvilespenningen med kapasiteten minus forbruket. Laveste verdi blir startanslag. Temperatur og nylig belastning påvirker spenningsanslaget.

- **Første måling er 0 mAh.** Startvarslene under gjelder også delvis ladede batterier. Manglende måling gir **NO mAh**.
- **Telleren viser allerede forbruk.** Avvik opptil 10 prosentpoeng godtas automatisk. Over 10 til og med 20 poeng gir **SMART REVIEW**. Sjekk batteri og teller før du godkjenner. Over 20 poeng bruker en ny, stabil kontroll laveste anslag med samme startvarsler som ved null forbruk.
- **Telleren gikk bakover under bruk.** Da gjelder en egen kontroll. Se [Koble til batteriet igjen](#koble-til-batteriet-igjen).

| Start med standardgrenser | Visning og lyd | Hva du gjør |
| --- | --- | --- |
| 70 % eller mer | Grønt uten startpip | Se at ladenivået virker rimelig. |
| 50 til 69 % | Gult **ACCEPT PACK**, enkeltpip hvert femte sekund | Kontroller pakken. Velg **Accept battery... → Confirm** for å få grønn indikator og slå av startpipet. |
| Under 50 % | Rødt **LOW START**, gjentatte dobbeltpip | Startvarslet kan ikke avstilles med godkjenning. |

![Smart Fuel viser gult ACCEPT PACK ved 60 %, 23,2 V og 1980 mAh igjen](images/smart-fuel-start.png)

6S-pakken på 3300 mAh i bildet starter på 60 % med 1980 mAh igjen. Godkjenning beholder denne verdien. Etter ytterligere 100 mAh forbruk gjenstår 1880 mAh, omtrent 57 %. Når spenningen stiger i glideflukt, øker ikke restkapasiteten.

Under **Advanced settings → Motor battery** kan du justere **Smart warning** (normalt 70 %) og **Smart critical** (50 %). Critical holdes lavest. En gul start kan ikke lenger godkjennes hvis nivået faller under critical. Vanlig forbruk ned gjennom 70 % utløser ingen startvarsling. **Alerts → Low battery alert** styrer et eget varsel ved **Battery reserve** (normalt 30 %). Reservegrensen kan overstyre grønn visning.

### Koble til batteriet igjen

- Et kort telemetriavbrudd gir streker i stedet for manglende målinger. Hvis pakkespenningen er tilgjengelig og telleren står stille eller øker, kan SoarDeck fortsette fra det opprinnelige anslaget selv etter et lengre bortfall av strøm- eller mAh-data. En teller som ikke har fått med seg alt forbruket, kan gi for høy restkapasitet.
- Ved uventet tellerfall åpner du **Accept battery...** for forklaring på **COUNTER RESET** eller **SMART BLOCKED**. En uventet nullstilling med avvik over 20 poeng kan ikke godkjennes. Sjekk valgt mAh-kilde. På bakken kobler du fra pakken og lar **NO VOLTAGE** stå gjennom hele **Pack loss delay** før du kobler til igjen. Med standard 10 s kan du vente omtrent 12 s fra meldingen vises.
- Etter registrert frakobling kan en gammel verdi gå til null én gang innen tre sekunder fra komplette målinger i ro. Vent på en ny kontroll på 10 s. Endret batterikilde, metodebytte eller omstart krever også ny kontroll og kan gi et annet anslag. Tidligere godkjenning overføres ikke.

### Hvilestrøm og manuell kontroll

Begge metodene som bruker telleren, har en strømgrense på 0,15 A per 1000 mAh kapasitet, avgrenset nedover av **Idle current floor** og oppover til 1,5 A. Med standard minstegrense 0,3 A blir grensen 0,3 A for 1500 mAh og 0,495 A for 3300 mAh. Servobelastning kan avbryte kontrollen. Minstegrensen kan justeres fra 0,3 til 1,5 A i trinn på 0,1 A under **Advanced settings**. En endring starter ny kontroll.

Med **Switch + throttle** må motorbryteren være av selv på tomgang. Med **Switch or current** må valgt bryter stå på eller under **Motor ON above**. Uten bryter må strømmen også være under **Motor current gate**. Appen sjekker målingene igjen ved bekreftelse.

**Consumed mAh** har egne regler. Denne metoden krever også 10 s stabil spenning og lav strøm. Opptil 10 poeng kan godtas automatisk. Over 10 til og med 20 poeng kontrollerer du pakken og bruker **Battery counter → Accept...**. Over 20 poeng er godkjenning sperret. LiFe krever manuell bekreftelse. Uventet tellerfall krever ny kontroll og uttrykkelig godkjenning. Åpne **Accept battery...** for forklaring ved stopp.

## Flytid og motortid

Åpne **Configure widget → Flight / motor**. **Flight active switch** har forrang. La bryterfeltet stå tomt for å bruke **Flight start**. Velg **Flight timer from → Flight switch / manual** for å se SoarDecks flytid. **ETHOS timer** viser en radiotimer mens SoarDeck fortsatt bruker egen flystatus til motortid og logg.

| Flight start | Hva som starter flygingen |
| --- | --- |
| Manual (standard) | **Start flight** i widgetmenyen. Med loggen på får du påminnelsen **START FLIGHT TO LOG**. |
| Automatic | To sammenhengende sekunder med motorgang og gyldig høyde eller målt VSpeed, eller høydestart som beskrevet under. |
| Height only | Tre sammenhengende sekunder på eller forbi høydegrensen på samme side av startstedet. Motorgang alene har ingen virkning. |

Sett **Autostart height** fra 1 til 200 m. **Height direction** gir valgene **Above launch**, **Below launch** og **Either direction**. Standard er fortsatt 15 m over startstedet. **Relative to zero** bruker nullpunktet du satte på bakken. **Sensor altitude** bruker endringen fra første gyldige høyde i økten.

**Hangstart.** Velg **Height only**, **5 m** og **Either direction**. Hold minst +5 m eller høyst −5 m i tre sekunder. Bortfall, sideskifte eller retur innenfor grensen starter opptellingen på nytt. Tiden med motor og tiden forbi høydegrensen telles hver for seg.

Motorstopp lar glideflukten fortsette. Etter **End flight** må gyldig høyde være innenfor grensen igjen før ny automatisk start. I Automatic må også motoren være av. Et databrudd alene opphever ikke sperren. En automatisk startet flyging avsluttes ved vedvarende telemetribortfall gjennom **Pack loss delay** (Advanced settings, 3 til 120 s, normalt 10 s).

På bakken nullstiller **New flight → Reset...** appens tider, maksimal høyde, høydegevinst, snitt og historikk. Høydereferansen og batteriforbruket beholdes.

### Motorregistrering med bryter og gass

Gå til **Configure widget → Flight / motor** og velg **Motor detection → Switch + throttle**.
Velg **Motor active switch** og **Throttle source**. Bruk **Motor ON above** til å angi når bryteren
er på. Sett **Throttle low (raw)** og **Throttle high (raw)** til kildeverdiene ved tomgang og full
gass. Velg deretter prosentgrensen i **Motor throttle above**.
Disse grensefeltene ligger under **Advanced settings**.

**Motor ready** vises når bryteren er på og gassen er på eller under grensen. Over grensen vises
**Motor on**, motortiden teller under flyging, og motorperioden markeres i høydehistorikken.
Velg **History plot → Altitude** under **History / extra fields** for å se markeringen. Statusen viser
hva bryteren og gasskilden melder. [Se bildeeksempel](Bildeguide-norsk.md#motor-ready-og-motor-on).

## Kopi av oppsettet

Hvis oppsettet er tomt, henter SoarDeck automatisk inn modellens kopi fra `/scripts/` (`sd…a.cfg` og `sd…b.cfg`). Det kan skje når du fjerner widgeten og legger den til igjen. **SETUP RESTORED FROM BACKUP** vises i to minutter. **SETUP RESTORED - CHECK SOURCES** betyr at en kilde ikke kunne gjenopprettes. Kontroller feltene i Configure selv om **TELEMETRY UNAVAILABLE** dekker meldingen.

**Backup not updated** gjelder ekstrakopien. Sjekk lagringen og la appen få tid til å prøve igjen før modellbytte. For å starte helt på nytt tar du kopi av modell og skript, fjerner widgeten og legger de to tilhørende oppsettfilene til side før du legger inn widgeten igjen.

## Flylogg

1. Åpne **Configure widget → Flight log**, og slå på **Enable log**. Velg hvor mye flytid som
   kreves for at flygingen skal telle, i **Flight minimum** (Advanced settings).
2. Bruk valgt flybryter eller [valgt startmåte](#flytid-og-motortid). Loggen trenger gyldig høyde eller VSpeed. Ved bortfall pauser opptellingen. **LONGEST GLIDE** krever både høyde og vario og kjent motor av. Manglende data eller motorgang bryter perioden.
3. Åpne **Flight log** i widgetmenyen for å se pågående eller sist registrerte flyging.
   Velg **Dashboard** i samme meny for å gå tilbake til instrumentene.

Loggen viser flytid, høyde- og variografer, stig og synk, og tilgjengelige fart- og linkmålinger.
Motorglidere får også motortid og tilgjengelige batterimålinger. **Auto-open log** og
**Extra log delay** (Advanced settings) lar loggen åpnes etter en registrert flyging når widgeten har fokus. Flytelleren
lagres per modell. Detaljene fra flygingen er tilgjengelige fram til omstart eller modellbytte. SoarDeck
lastes bare for modeller som bruker appen, og slippes igjen når du bytter til en modell uten den.
[Se bildeeksempel](Bildeguide-norsk.md#se-gjennom-en-flyging).

## Alerts

**Low battery alert** og **Low RX voltage alert** er på i et nytt oppsett. En oppgradering lar et varsel du har slått av, være av.

![Varsler med batterireserve, grense for mottakerspenning og høydegrense](images/soardeck-setup-alert.png)

| Felt | Hva det gjør |
| --- | --- |
| Low battery alert | Motorseilfly. Lyd ved **Battery reserve** eller lavere, også med Smart Fuel og Voltage estimate. Et spenningsestimat må være lavt i fem sekunder først. Smart Fuel har egne startpip. |
| Battery reserve | 1–90 %, normalt 30 %. |
| Low RX voltage alert | To korte pip og **LOW RX VOLTAGE** etter to sekunder ved grensen eller lavere. Varselet følger **RX voltage**. Slår du det av, forsvinner både lyd og tekst. |
| RX voltage limit | 3,0–10,0 V, normalt 4,5 V for 5 V-forsyning. Tilpass den til mottakerstrømmen. |
| Height alert | Av som standard. Sett grensen først, og slå på varselet. |
| Height limit | I meter for valgt høydereferanse. |
| Repeat interval (Advanced settings) | Tid mellom gjentakelser, normalt 15 sekunder. Endrer ikke variopipene i ETHOS. |

### Velg RX voltage limit

| Mottakerstrøm | Utgangspunkt |
| --- | --- |
| 5 V BEC eller 4-cellers NiMH | 4,5 V |
| 5-cellers NiMH | 5,6 V |
| 2S LiFe, Li-ion eller LiPo rett inn | Følg nedre grense fra batteriprodusenten. Den ligger godt over 4,5 V. |
| 1S-forsyning | Omtrent 3,5 V |

En levende måling på 0 V regnes som lav. En mistet sensor viser streker og gir ikke dette varselet.

![Mottakerspenning på 4,4 V med LOW RX VOLTAGE](images/low-rx-voltage.png)

## Preview

**Synthetic preview** viser illustrasjonsverdier med appvarsler, ekte flytelling og batterigodkjenning
deaktivert. Slå den av for levende telemetri, og bruk variobryteren separat.
