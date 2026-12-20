# Konfigurere SoarDeck

**SoarDeck 2026.12-v2** · Suite **26.12.2** · [Bildeguide](Bildeguide-norsk.md)

[English](Configuration.md) · [Oversikt og installasjon](../README.md)

## Etter oppdatering

Lagrede metoder og kilder beholdes. Kontroller målingene i Configure, særlig hvis kilder byttet plass ved en tidligere oppgradering. Ta kopi av modellen og **hele `/scripts/`** før oppdatering, inkludert løse innstillings- og tellerfiler. Smart Fuel, blanke batterifelt, egne startvarsler og nye startvalg kan lagres i et format eldre versjoner ikke leser. Ved tilbakeføring må du gjenopprette modell og skript fra samme kopi. Se [Kopi av oppsettet](#kopi-av-oppsettet).

## Velg modell og visning

Åpne **Configure widget → Model / appearance** og velg **Sailplane** eller **Motor glider**. Motor glider legger til motorbatteriet.

- **Display style** gir Deck med øyeblikksverdier, maksimal høyde og tidsveid snitt, Classic med runde instrumenter, Thermal med større snitt og historikk og Daylight med lys bakgrunn.
- **Model image** gir Selected model for ETHOS-bildet, Image file for egen fil og Hidden for ren instrumentvisning.
- **Units** gir Metric (m, m/s og km/t) og Imperial (ft, ft/min og mph).

På motorseilfly viser **Classic**, **Thermal** og **Daylight** hele batterirammen også på mindre skjermer. **Daylight** bruker en mørkere ramme og pol mot den lyse bakgrunnen. **Deck** har en liggende indikator. [Se Daylight med og uten modellbilde](Bildeguide-norsk.md#daylight).

Bildet kan være en BMP-fil fra Image manager i FrSky Suite eller en vanlig
**8-bit RGB/RGBA PNG**, gjerne med gjennomsiktig bakgrunn. Bildet kan ha høyst
**160 000 piksler**, bredde 800 og høyde 480. Velg **480 × 320** eller **480 × 272** under
**Output size** i Image manager. Størrelsen **800 × 480**, som kan være merket Recommended der,
overskrider pikselgrensen, og bildefeltet viser da «Image too large: max 160k pixels».
Et bilde på 320 × 180 passer godt. Et større bilde blir ikke skarpere. Vil du beholde et
bilde på 800 × 480 som modellbilde i ETHOS, lagrer du en mindre kopi og velger den med
**Model image = Image file**. Sideforholdet beholdes. Velg Hidden for ren instrumentering.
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

Finn sensorene i **ETHOS → Telemetry** først. Velg modelltype og åpne **Configure widget → Sensor setup**. Statusen viser aktive kilder når skjemaet åpnes. Se etter manglende eller frakoblede kilder, gamle målinger og feil enhet. Åpne på nytt for ny vurdering. På ETHOS 1.6.8 bruker du de manuelle kildefeltene.

1. På et nytt oppsett velger du **Suggest sensors**. Sjekk navn og enheter og velg **Apply... → Use suggestions**. Bruk høyde og VSpeed fra samme barometer.
2. Etter sensorbytte eller nytt søk i ETHOS velger du **Remap sensors**. Velg **Keep**, ny sensor eller **Remove link** per felt. Remove link fjerner bare koblingen i widgeten. Du kan bytte om to kilder samtidig. Se i listene også ved **0 suggested**.
3. Velg **Apply...**, kontroller antall endringer og bekreft med **Apply changes**. **Cancel** lar lagrede koblinger stå. **Clear** forkaster forslaget. Remap sensors beholder batterimetoden. Sjekk brytere, gass og andre manuelle valg separat.
4. Etter bytte av høydekilde nullstiller du høyden på bakken. Etter bytte av batterikilde må du vente på ny batterikontroll. Mangler mAh, opprett en **Consumption**-sensor fra riktig strømkilde i ETHOS og søk på nytt.

![Remap sensors med SFAlt som høydekilde og SFVSpd som kilde for vertikalfart](images/sensor-remap.png)

[Skjermbildene](images/README.md) er fra X20RS-EU-simulatoren med ETHOS 26.2.1. Over ser du kontroll av eksisterende koblinger. De fire trinnene under viser **Suggest sensors** i et nytt oppsett. Navn og antall treff avhenger av modellen din.

<table>
<tr><td><img src="images/sensor-setup-menu.png" alt="Configure widget med Advanced settings av"><br><b>1. Åpne Sensor setup</b></td><td><img src="images/sensor-setup-scan.png" alt="Fem foreslåtte kilder og fire felt som krever et valg"><br><b>2. Velg Suggest sensors</b></td></tr>
<tr><td><img src="images/sensor-setup-choices.png" alt="Link / Rx VFR gir valget mellom RSSI og VFR"><br><b>3. Velg VFR for å vise prosent</b></td><td><img src="images/sensor-setup-confirm.png" alt="Use suggestions lagrer seks valgte kilder"><br><b>4. Sjekk antallet før du lagrer</b></td></tr>
</table>

Når du velger **VFR** i tillegg til de fem forslagene, lagrer **Use suggestions** seks koblinger. Høydekilden står fortsatt tom i eksemplet. Velg høyde fra samme barometer som gir **VSpeed** før du flyr.

## Velg høyde og VSpeed

Oppdag mottaker/sensorer i ETHOS-telemetri først. Velg etter faktisk måling, ikke bare et kjent navn.
En mottaker med integrert barovario eller et kompatibelt løst variometer kan gi høyde og vertikalfart.
Har du flere barometre, velg et sammenhørende høyde-/VSpeed-par.

1. Sett **Altitude source** til en levende høydemåling i meter eller fot.
2. Sett **VSpeed source** til målt vertikalfart, normalt i m/s.
3. Velg **Altitude reference → Relative to zero**, og bruk **Zero altitude → Zero...** på bakken.
   Gjenta ved starten av hver flyøkt.
4. La **Derive vario from alt** være av når en ordentlig VSpeed-kilde finnes.

Relativ modus viser `ALT REL` fra nullpunktet. Dette er ikke terrengfølgende AGL.
**Sensor altitude** viser kildens høyde uendret. Referansen avhenger av sensoren og ETHOS-oppsettet.
Appen etablerer ikke QNH eller høyde over havet. Nullstilling sperres under aktiv flyging, med motoren
i gang, eller når en valgt fly-/motorbryter har ukjent tilstand.

I **Relative to zero** starter **Zero altitude** også maksimal høyde, høydegevinst, snitt og historikk
på nytt fra nullpunktet. Fly-/motortid og batteriforbruk beholdes. I **Sensor altitude** lagres bare et
nullpunkt for senere relativ visning. Høyden, statistikken og historikken i sensorvisningen beholdes.

Bytte av **Altitude source** sletter det lagrede relative nullpunktet og starter høydestatistikk,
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

Velg **RX voltage**, **TX voltage** og **Link / Rx VFR** under RX / link. Bruk mottakerens aktuelle
linkmåling. Enheten skiller prosent fra dB. RX-spenning er mottakerens/BEC-ens forsyning og er ikke
motorbatteriets ladetilstand.

Slå bare på **Show pitot airspeed** med en reell pitotkilde. **Show GPS ground speed** bruker en separat
GPS-fartskilde. GPS-bakkefart er ikke IAS og kan ikke gi stallindikasjon. Verken pitot eller GPS trengs
for grunnvisningen med høyde og vario.

## Konfigurer motorbatteriet

Velg **Model type → Motor glider**. Under **Motor battery** fyller du ut **Chemistry**, **Cells** og **Capacity** for batteriet i modellen. På nye oppsett står feltene tomme. **SETUP BATTERY** vises til alle tre er fylt ut. Velg spenning målt direkte på pakken. RX-spenningen kan være regulert.

| Remaining from | Kilder og batteri | Hva som vises |
| --- | --- | --- |
| Smart Fuel (standard på nye oppsett) | LiPo eller LiHV, Pack voltage, Current og Consumed mAh fra samme pakke | Laveste startanslag, deretter trekkes målt forbruk fra |
| Consumed mAh | Pack voltage, Current og Consumed mAh | Kapasitet minus kontrollert tellerverdi |
| Percent sensor | Percent source fra 0 til 100 % | Prosenten fra sensoren |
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

Under **Advanced settings → Motor battery** kan du justere **Smart warning** (normalt 70 %) og **Smart critical** (50 %). Critical holdes lavest. En gul start kan ikke lenger godkjennes hvis nivået faller under critical. Vanlig forbruk ned gjennom 70 % utløser ingen startvarsling. **Audio / alerts → Low motor battery** styrer et eget varsel ved **Battery reserve** (normalt 30 %). Reservegrensen kan overstyre grønn visning.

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

## Varsler og forhåndsvisning

Slå på **Height alert**, og sett **Height limit** i meter for valgt høydereferanse.
**Alert repeat** (Advanced settings) gjelder appens høyde-/batterivarsler, ikke variopipene i ETHOS.

**Synthetic preview** viser illustrasjonsverdier med appvarsler, ekte flytelling og batterigodkjenning
deaktivert. Slå den av for levende telemetri, og bruk variobryteren separat.
