# Configure SoarDeck

**SoarDeck 2026.12-v3** · Suite **26.12.3** · [Illustrated walkthrough](Walkthrough.md)

[Norsk](Konfigurasjon-norsk.md) · [Overview and installation](../README.md)

## After updating

The update keeps saved methods and sources. Open Configure and check the readings, especially if sources moved during an earlier update. Back up the model and **all of `/scripts/`** before updating, including the separate settings and counter files. Smart Fuel, blank pack fields, custom start warnings and new launch options may save a format that older versions cannot read. An unchanged setup can still be read by 2026.12-v2. A changed **RX voltage limit**, or **Low RX voltage alert** turned off, is saved in a newer format. 2026.12-v2 then shows a settings error and leaves the setup untouched. Going back requires the model and scripts from the same backup. See [Setup copy](#setup-copy).

## Choose the model and view

Open **Configure widget → Model** and choose **Sailplane** or **Motor glider**. Motor glider adds the motor-battery panel. The other choices are under **Appearance**.

- **Display style** offers Deck for live values, maximum altitude and time-weighted climb, Classic for round instruments, Thermal for a larger average and history, and Daylight for a light background.
- **Image source** offers Selected model for the ETHOS picture, Image file for your own file and Hidden for an instrument-only view.
- **Units** offers Metric (m, m/s and km/h) and Imperial (ft, ft/min and mph).

On motor gliders, **Classic**, **Thermal** and **Daylight** keep the full battery outline visible on smaller screens. **Daylight** uses a darker outline and terminal against its light background. **Deck** uses a horizontal bar. [Compare Daylight with and without a picture](Walkthrough.md#daylight).

The picture can be a BMP file from FrSky Suite's Image manager or an ordinary
**8-bit RGB/RGBA PNG**, preferably with a transparent background.
The image must have at most **160,000 pixels**, width at most 800 and height at most 480.
In Image manager, set **Output size** to **480 × 320** or **480 × 272**. The **800 × 480**
size, which may be marked Recommended there, exceeds the pixel limit, and the image area
then shows "Image too large: max 160k pixels". A 320 × 180 picture fits comfortably. A larger
picture does not look sharper. To keep an 800 × 480 picture as the model picture in
ETHOS, save a smaller copy and select it with **Image source = Image file**.
The aspect ratio is retained. Hidden is the correct choice for an instrument-only display.
For **Image file**, copy the picture to `/bitmaps/models/` on the radio, then select it in the
**Image file** field. Model pictures are separate from the widget ZIP.

## Use a full-screen widget area

The widget area must match the radio's actual LCD width and height. A smaller LCD also qualifies when the widget uses the full screen. A split area shows **Full screen required**
and clears the old instrument view. Restore a full-screen area to resume the instruments automatically.
If the LCD dimensions are unavailable or invalid, **Screen size unavailable** is shown and the app retries
at a bounded rate. Telemetry processing, battery qualification, timers, history and alerts continue.

## Advanced settings

**Configure widget** opens with the everyday settings. Turn on **Advanced settings** at the top and reopen Configure to show tuning fields such as damping, timeouts and motor and log thresholds. Hidden fields keep their values and continue to work. The switch returns to OFF after a restart. Fields marked **(Advanced settings)** below appear only when it is on.

## Sensor setup

Choose every telemetry sensor here, once. Run sensor discovery in **ETHOS → Telemetry** and choose the model type first. Switches, throttle, methods and limits stay with the function they belong to.

<table>
<tr><td><img src="images/soardeck-setup-sensors.png" alt="Altitude, vertical speed, airspeed, ground speed, receiver and pack voltage in Sensor setup"><br><b>Flight readings and receiver</b></td><td><img src="images/soardeck-setup-sensors-more.png" alt="Current, consumption, cell voltage and transmitter voltage in Sensor setup"><br><b>Motor battery and transmitter</b></td></tr>
</table>

| Field, in menu order | Required measurement and use |
| --- | --- |
| Altitude | Live altitude in **m** or **ft**. |
| VSpeed | Live vertical speed, normally in **m/s**, from the same barometer. Grey with **Derive vario from alt**. |
| Pitot airspeed | Airspeed from a pitot sensor. Shown with **Show pitot airspeed**. |
| GPS ground speed | Speed from a GPS sensor. Shown with **Show GPS ground speed**. |
| RX voltage | Receiver supply in **V**. Also watched by **Low RX voltage alert**. |
| RF (RSSI / VFR) | Receiver link as RSSI in **dB** or VFR in **%**. |
| Pack voltage | Motor glider. Total motor-battery voltage in **V**. |
| Current | Motor glider. Current from the same pack in **A**. |
| Consumed mAh | For **Smart Fuel** and **Consumed mAh**. Consumption from the same pack. |
| Battery % | For **Percent sensor**. Remaining charge from 0 to 100%. |
| Lowest cell voltage | Motor glider. A measured value for the weakest cell. |
| TX voltage | Transmitter battery. The radio's own battery source is chosen from the start. |
| All source types (Advanced settings) | Opens the ordinary source list for every field, for example for a Lua source or an analog input. Applies when Configure reopens. |

A sensor you pick by hand is saved at once. Choose **---** to remove a link. Grey fields belong to another method or model type and keep their sensor. Zero the altitude on the ground after changing the altitude sensor. A new battery sensor starts a fresh battery check. If consumed mAh is missing, create a **Consumption** sensor in ETHOS from the correct current sensor and scan again.

On ETHOS 1.6.8 the page has ordinary source fields. Pick each sensor yourself. **Suggest** and **Remap** need ETHOS 26.2.

### Check the sensors in use

The line under **Find sensors** checks the links in use when the form opens. **Check 2 | RX voltage - missing** means that two fields need attention and names the first. **No missing sensors.** means that nothing was found.

| Status | What to do |
| --- | --- |
| missing | No sensor is chosen for a field in use. Choose one. |
| unavailable | ETHOS no longer lists the sensor and the field shows **---**. Choose again or use **Remap**. |
| offline / stale | The sensor sends nothing, or its last reading is older than three seconds. Turn the model on and reopen the form. |
| wrong unit / telemetry required | The source does not fit the field or the battery method. Choose another sensor. |

### Suggest sensors on a new model

**Suggest** fills empty fields. It never replaces a sensor that ETHOS still lists, even if it is offline. In this example SoarDeck suggests eight sensors. Both RSSI and VFR fit **RF**, so you choose that one yourself. Names and match counts depend on your model, and unused fields can stay empty.

<table>
<tr><td><img src="images/sensor-setup-menu.png" alt="Sensor setup below Model"><br><b>1. Open Sensor setup</b></td><td><img src="images/sensor-setup-scan.png" alt="Eight sensors suggested, with RF left to choose"><br><b>2. Press Suggest and check each name</b></td></tr>
<tr><td><img src="images/sensor-setup-choices.png" alt="RSSI 2.4G and VFR 2.4G to choose from for RF"><br><b>3. Choose RF. It is saved at once</b></td><td><img src="images/sensor-setup-confirm.png" alt="Dialog asking whether to save eight suggested sensors"><br><b>4. Apply... → Use suggestions</b></td></tr>
</table>

Suggestions show in the fields right away, but they are **not saved until you confirm**. Check that **Altitude** and **VSpeed** come from the same barometer. If a match is wrong, choose another sensor in that field first. **Clear** drops the suggestions. Look for **Suggestions saved.**

### Remap after a new sensor discovery

**Remap** also reviews existing links. Turn the model on first. It replaces sensors that are gone and can swap two sensors in one step.

![Remap with two replacements waiting for Apply](images/sensor-remap.png)

Here two old sensors are gone and **Remap** has found their replacements. Check the names, choose **Apply...** and read the counts. **Apply changes** saves them and **Cancel** leaves the saved links untouched. Look for **Sensor links updated.** The battery method stays the same.

Verify switches and throttle separately after a new discovery. The [screenshots](images/README.md) come from the X20RS-EU simulator running ETHOS 26.2.1.

## Select altitude and VSpeed

Discover the receiver/sensors in ETHOS telemetry first. Select sources by their actual measurement,
not just by a familiar name. An integrated receiver barovario or a compatible external variometer
can provide altitude and VSpeed. Select a matching pair when more than one barometer is fitted.

1. In [Sensor setup](#sensor-setup), set **Altitude** to a live altitude measurement in metres or feet.
2. Set **VSpeed** to the live vertical-speed measurement, normally in m/s.
3. Under **Altitude / vario**, choose **Altitude reference → Relative to zero**, then use
   **Zero altitude → Zero...** while on the ground. Repeat at the start of each flying session.
4. Leave **Derive vario from alt** off when a real VSpeed source exists.

Relative mode shows `ALT REL`, measured from that zero. It is not AGL above the terrain.
**Sensor altitude** shows the sensor's altitude unchanged. Its reference depends on the sensor/ETHOS setup.
The app does not establish a QNH/MSL reference for it. Zeroing is blocked during an active flight,
with a running motor, or when a selected flight/motor switch has unknown state.

In **Relative to zero**, **Zero altitude** also restarts maximum height, height gain, averaging and
history from the new zero. Flight/motor times and battery consumption are kept. In **Sensor altitude**,
zeroing only stores a reference for later use in relative mode. The current altitude, statistics and
history are kept.

Changing the **Altitude** sensor clears the stored relative zero and restarts altitude statistics,
averaging and history. Zero the new source on the ground before using relative altitude.
Changing **Altitude reference** also restarts those statistics, averaging and history, while keeping
the stored relative zero. Both changes keep flight/motor times and battery consumption.

**Derive vario from alt** is a visual fallback when only altitude exists. It differentiates successive
valid altitude readings and labels the result as derived. Sensor resolution and update rate affect it.
It does not export a calculated VSpeed source for native audio. Ordinary barometric VSpeed is not
total-energy-compensated or netto lift.

## Set response and history

Start with **Vario scale ±5 m/s**, **Display damping Normal (1.5 s)** and **Average period 20 seconds**.
Choose **±1.5 m/s** for small models or weak lift. The other choices are ±2.5 and ±10 m/s. An upgrade keeps your selection. Damping changes the visual response only. Choose an average of 5, 10, 20 or 30 seconds. **Display damping**, **Average period** and **Data timeout** are under **Advanced settings**.

**History plot** selects altitude or vario. **History window** selects 30/60 seconds or 2/5 minutes.
Motor activity is marked separately. History does not locate a thermal. Missing data breaks the
history/average rather than joining readings across a telemetry gap.

**Data timeout** defaults to 3 seconds. Set it to suit the real sensor update rate. Invalid/stale sources
show dashes or unavailable status, without moving instruments. Display units may be Imperial, but
**Vario scale** choices remain in m/s and **Height limit** remains in metres as labelled in setup.

The timeout uses telemetry-sensor age. A Lua or calculated source must itself signal missing input.
SoarDeck cannot age a last numeric value that the source keeps holding.

## Configure native vario sound

SoarDeck uses ETHOS's native variometer audio. It does not generate continuous vario sound itself.

1. In ETHOS **Model → Special functions**, add **Play vario**.
2. Select the **same native VSpeed source** selected in SoarDeck.
3. Set **State → Enable** and choose a **physical activation switch** under **Active condition**
   so you can enable or silence it deliberately.
4. Set **Range** and **Center** in that function. Choose a silent center if wanted.
5. Under **System → General → Vario**, adjust volume, zero/max pitch and repeat to preference.

Climb uses rising-pitch beeps. Sink uses a continuous falling-pitch tone. Native audio runs independently
of which widget is visible. An `ETHOS` indication in SoarDeck identifies the audio arrangement, not an
audible/on-state measurement. Synthetic preview does not switch off a separately enabled native vario.
See [ETHOS Play vario](https://ethos-doc.frsky-rc.com/model-setup/special-functions/) and
[Vario audio settings](https://ethos-doc.frsky-rc.com/system-setup/general/).

## Add relevant extra readings

Select **RX voltage**, **TX voltage** and **RF (RSSI / VFR)** in [Sensor setup](#sensor-setup). Use the receiver's appropriate
link measurement. The displayed unit distinguishes percent from dB. RX voltage is the receiver/BEC
feed and is not the motor battery's charge measurement. [Low RX voltage alert](#alerts) watches it.

Choose **Pitot airspeed** or **GPS ground speed** in Sensor setup, then turn on **Show pitot airspeed** or
**Show GPS ground speed** under **History / extra fields**. Use a real pitot sensor for airspeed. GPS ground speed is not IAS and cannot supply a stall indication.
No pitot/GPS sensor is needed for basic altitude/vario operation.

## Set the motor battery

Choose **Model type → Motor glider**. Under **Motor battery**, enter **Chemistry**, **Cells** and **Capacity** for the fitted pack. They start blank on new setups. Until all three are set, **SETUP BATTERY** replaces the remaining charge. Choose the pack sensors in [Sensor setup](#sensor-setup). Use direct pack voltage. RX voltage may come from a regulated supply.

| Remaining from | What to select | How to read it |
| --- | --- | --- |
| Smart Fuel (default on new setups) | LiPo or LiHV, Pack voltage, Current and Consumed mAh from one pack | Starts from the lower estimate, then follows the counter |
| Consumed mAh | Pack voltage, Current and Consumed mAh | Capacity minus the checked counter |
| Percent sensor | Battery % from 0 to 100% | Sensor reading only |
| Voltage estimate | Pack voltage | Approximate charge from voltage |

Choose **Lowest cell voltage** only for a measured cell value. Pack voltage divided by cell count gives the average.

### Smart Fuel

Keep the motor off and disarmed. **CHECKING PACK** counts down over **10 continuous seconds** of low current with at most **0.20 V** variation across the pack. The check works while the flight timer runs and without an altitude reference. **MOTOR ARMED**, **HIGH CURRENT** or **VOLT UNSTABLE** tells you what interrupted it.

SoarDeck compares resting voltage with capacity minus consumed mAh. The starting estimate is the lower of the two. Temperature and recent load affect the voltage estimate.

- **First measured value of 0 mAh.** The start warnings below apply even to a partly charged pack. A missing counter shows **NO mAh**.
- **Counter already above zero.** A difference up to 10 percentage points passes automatically. Above 10 through 20 points, **SMART REVIEW** asks you to check the pack and meter before confirming. Above 20 points, a fresh, stable check uses the lower estimate and applies the same start warnings as a zero start.
- **Counter went backwards during use.** A separate check applies. See [Reconnect a pack](#reconnect-a-pack).

| Start at default limits | Indication | Action |
| --- | --- | --- |
| 70% or more | Green, no start tone | Check that the displayed charge looks right. |
| 50% to 69% | Yellow **ACCEPT PACK**, single beep every five seconds | Check the pack. Choose **Accept battery... → Confirm** to silence the start warning and turn the indicator green. |
| Below 50% | Red **LOW START**, repeated double beep | The start warning cannot be silenced by accepting the pack. |

![Smart Fuel showing yellow ACCEPT PACK at 60%, 23.2 V and 1980 mAh remaining](images/smart-fuel-start.png)

The 6S, 3300 mAh pack shown here starts at 60% with 1980 mAh left. Confirmation keeps this value. Another 100 mAh of use leaves 1880 mAh, about 57%. Voltage recovery during a glide does not add charge.

Under **Advanced settings → Motor battery**, adjust **Smart warning** (default 70%) and **Smart critical** (50%). Critical stays below warning. A yellow start can no longer be accepted if the pack has dropped below critical. Crossing 70% in normal use does not trigger a start warning. **Alerts → Low battery alert** controls a separate alarm at **Battery reserve** (default 30%). The reserve can override green.

### Reconnect a pack

- If telemetry briefly drops out, missing readings show dashes. If pack voltage remains available and the counter stays level or increases, SoarDeck can resume the original estimate even after a longer loss of current or mAh data. A counter that missed actual consumption can overstate the remaining charge.
- If a counter falls unexpectedly, check **COUNTER RESET** or **SMART BLOCKED** via **Accept battery...**. An unexplained reset with a discrepancy over 20 points cannot be accepted. Check the selected counter. On the ground, disconnect the pack and let **NO VOLTAGE** remain for the full **Pack loss delay** before reconnecting. With the default 10 s, allow about 12 s after the message appears.
- After a detected disconnect, the old counter may settle to zero once within three seconds of complete idle readings. Allow a fresh 10 s check. Changing a battery source, switching methods or restarting the radio also requires a new check and can change the estimate. Previous approval does not transfer.

### Current limit and manual checks

Both counter methods use an idle limit of `min(1.5 A, max(Idle current floor, 3 × capacity_mAh / 20000))`. The default floor of 0.3 A gives 0.3 A on a 1500 mAh pack and 0.495 A on a 3300 mAh pack. Servo load can interrupt the check. Under **Advanced settings**, set **Idle current floor** from 0.3 to 1.5 A in 0.1 A steps. Changing it restarts the check.

With **Switch + throttle**, switch the motor off even at idle. With **Switch or current**, the selected switch must be at or below **Motor ON above**. Without a switch, current must also be below **Motor current gate**. Confirmations recheck the inputs.

**Consumed mAh** keeps its own rules. It also needs 10 s of stable voltage and low current. Up to 10 points can pass automatically. Above 10 through 20 points, check the pack and use **Battery counter → Accept...**. Above 20 points approval is blocked. LiFe requires manual confirmation. An unexpected counter drop requires a new check and explicit approval. Open **Accept battery...** to see the reason for a stop.

## Flight and motor time

Open **Configure widget → Flight / motor**. **Flight active switch** takes priority. Leave it unassigned to use **Flight start**. Use **Flight timer from → Flight switch / manual** to see SoarDeck's time. **ETHOS timer** displays a radio timer while SoarDeck still uses its own flight state for motor time and logging.

| Flight start | What starts the flight |
| --- | --- |
| Manual (default) | **Start flight** in the widget menu. With logging enabled, **START FLIGHT TO LOG** reminds you to start. |
| Automatic | Two continuous seconds of motor operation with live altitude or measured VSpeed, or the height trigger below. |
| Height only | Three continuous seconds at or beyond the selected height on one side of launch. Motor operation alone has no effect. |

Set **Autostart height** from 1 to 200 m. **Height direction** offers **Above launch**, **Below launch** and **Either direction**. The default remains 15 m above launch. **Relative to zero** uses the zero you set on the ground. **Sensor altitude** uses the change from the first valid altitude in the session.

**Slope example.** Choose **Height only**, **5 m** and **Either direction**. Stay at or above +5 m or at or below −5 m for three seconds. A gap, a change of side or a return inside the band restarts the interval. The motor and height intervals count separately.

Motor stop leaves the glide running. **End flight** prevents another automatic start until a valid height is back inside the band. In Automatic the motor must also be off. A telemetry gap alone cannot rearm the trigger. A flight started automatically ends after sustained telemetry loss for **Pack loss delay** (Advanced settings, 3 to 120 s, default 10 s).

On the ground, **New flight → Reset...** clears the widget timers, maximum height, gain, average and history. It keeps the altitude reference and battery consumption.

### Motor detection with a switch and throttle

Under **Configure widget → Flight / motor**, set **Motor detection → Switch + throttle**.
Select **Motor active switch** and **Throttle source**. Use **Motor ON above** to define when
the switch is on. Set **Throttle low (raw)** and **Throttle high (raw)** to the source readings
at idle and full throttle, then choose the percentage under **Motor throttle above**.
These threshold fields are under **Advanced settings**.

**Motor ready** means the switch is on and the throttle is at or below the chosen threshold.
Above it, SoarDeck shows **Motor on**, adds motor time during the flight and marks the motor run
in **Altitude history**. Select **History plot → Altitude** under **History / extra fields** to see the
marking. Motor status describes the selected controls. [Illustrated example](Walkthrough.md#motor-ready-and-motor-on).

## Setup copy

If the stored setup is empty, SoarDeck automatically restores the model’s copy from `/scripts/` (`sd…a.cfg` and `sd…b.cfg`). This can happen after removing and adding the widget again. **SETUP RESTORED FROM BACKUP** appears for two minutes. **SETUP RESTORED - CHECK SOURCES** means a source could not be restored. Check the fields in Configure even if **TELEMETRY UNAVAILABLE** covers the notice.

**Backup not updated** concerns the extra copy. Check storage and allow time for automatic retries before switching models. To start from scratch, back up the model and the scripts, then remove the widget and set aside both matching setup files before adding it again.

## Flight log

1. Open **Configure widget → Flight log** and turn on **Enable log**. Set **Flight minimum**
   (Advanced settings) to the flight time required to count a flight.
2. Use the assigned flight switch or your selected [flight start mode](#flight-and-motor-time). Logging needs live altitude or VSpeed. Missing data pauses counted time. **LONGEST GLIDE** needs both altitude and vario and a known motor-off state. Missing data or a motor run breaks the interval.
3. Open **Flight log** from the widget menu to see the current or last counted flight. Choose
   **Dashboard** from the same menu to return to the instruments.

The log shows flight time, altitude and vario graphs, climb and sink, and available speed and link
readings. Motor gliders also show motor time and available battery readings. **Auto-open log** and
**Extra log delay** (Advanced settings) let the log open after a counted flight when the widget has focus. The flight
count is saved per model. Flight details are available until a restart or model change. SoarDeck
loads only for models that use it and is released again when you switch to a model without it.
[Illustrated example](Walkthrough.md#review-a-flight).

## Alerts

**Low battery alert** and **Low RX voltage alert** are on in a new setup. An upgrade keeps an alert you turned off.

![Alerts with battery reserve, RX voltage limit and height limit](images/soardeck-setup-alert.png)

| Field | What it does |
| --- | --- |
| Low battery alert | Motor gliders. Sound at or below **Battery reserve**, also with Smart Fuel and Voltage estimate. A voltage estimate must stay low for five seconds first. Smart Fuel start beeps are independent. |
| Battery reserve | 1–90%, default 30%. |
| Low RX voltage alert | Two short beeps and **LOW RX VOLTAGE** after two seconds at or below the limit. It watches **RX voltage**. Turning it off removes both sound and text. |
| RX voltage limit | 3.0–10.0 V, default 4.5 V for a 5 V supply. Set it for your receiver supply. |
| Height alert | Off by default. Set the limit first, then turn it on. |
| Height limit | In metres for the selected altitude reference. |
| Repeat interval (Advanced settings) | Time between repeats, default 15 seconds. It does not change native vario beeps. |

### Choose the RX voltage limit

| Receiver supply | Starting point |
| --- | --- |
| 5 V BEC or 4-cell NiMH | 4.5 V |
| 5-cell NiMH | 5.6 V |
| 2S LiFe, Li-ion or LiPo connected directly | Follow the battery maker's lower limit. It is well above 4.5 V. |
| 1S supply | About 3.5 V |

A live reading of 0 V counts as low. A lost sensor shows dashes and does not sound this alert.

![Receiver voltage at 4.4 V with LOW RX VOLTAGE](images/low-rx-voltage.png)

## Preview

**Synthetic preview** shows illustrative readings with app alerts, real flight counting and battery
acceptance disabled. Turn it off for live telemetry, and use the native vario switch separately.
