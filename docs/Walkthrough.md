# SoarDeck illustrated walkthrough

[Home](../README.md) · [Full setup guide](Configuration.md) · [Norsk](Bildeguide-norsk.md)

The 16 layouts show SoarDeck **2026.12-v1** in the ETHOS **26.2.1** X20RS-EU simulator. The sensor values and history are illustrative. Use your model's own sources and units. If you have rediscovered the sensors in ETHOS, start with [Remap sensors](Configuration.md#sensor-setup).

## 1. Sailplane with a picture

Choose **Model type = Sailplane**, **Model image = Selected model**, **Units = Metric**.
Use the selected ETHOS model's picture. The example uses a sailplane picture.
The motor-battery area disappears and the sailplane instruments use the available space.

| SoarDeck field | Example source | Hardware / origin |
| --- | --- | --- |
| Altitude source | Altitude — m | Integrated barovario, e.g. ARCHER Plus GR8 |
| VSpeed source | VSpeed — m/s | Same integrated barovario |
| RX voltage | RxBatt — V | Receiver supply telemetry |
| Link / Rx VFR | Rx VFR — % | Receiver link telemetry |
| TX voltage | TX battery — V | Radio source |
| Flight timer from / ETHOS timer | ETHOS timer / Flight timer — s | A configured radio timer |
| Flight active switch | Flight | A deliberately selected switch for the app's flight state |

No motor-pack, pitot or GPS sensor is needed for this profile. **Show pitot airspeed** and **Show GPS ground speed** are off.
A compatible receiver without barovario can use an external **VARI ADV** and its matching Altitude/VSpeed pair.
An older VARI-H is an S.Port alternative. Match the sensor and receiver port protocol.

## 2. Multiplex Heron with a motor battery

Choose **Model type → Motor glider** and **Model image → Selected model**. Assign the picture in ETHOS. The gallery shows **92%** from **Percent sensor**. To reproduce that display, enter the pack details, choose **Motor battery → Remaining from → Percent sensor** and select the measured percentage under **Percent source**.

For a LiPo or LiHV pack with a current meter, try **Smart Fuel**, the default on new setups. Fill in these fields for the actual battery.

| SoarDeck field | Example | What to check |
| --- | --- | --- |
| Chemistry / Cells / Capacity | LiPo / 3 / 2200 mAh | Read the pack label. |
| Pack voltage | VFAS in V | Use the motor battery voltage. RX voltage may be regulated. |
| Current | Current in A | Measure the same pack. |
| Consumed mAh | Consumption in mAh | Use an ESC counter or a Consumption sensor created from Current in ETHOS. |
| Motor active switch | Motor | Check OFF and ON before use. |

With the motor off, wait for the 10-second check. A partly charged pack can start at 60% even when the counter reads zero. A yellow start needs **Accept battery... → Confirm** to silence its warning. Check the actual charge first. A red start cannot be approved. [How Smart Fuel handles a returning counter](Configuration.md#reconnect-a-pack).

### Read a battery check

With **Consumed mAh**, **Accept battery...** explains what to check when SoarDeck blocks approval. In this example,
the measured pack voltage is too low for the configured cell count. Compare the displayed setup
with the actual pack before trying again. [Battery setup](Configuration.md#set-the-motor-battery).

![SoarDeck battery check showing the configured pack and measured voltage](images/battery-check-detail.png)

### Motor ready and Motor on

With **Switch + throttle**, the armed switch shows **Motor ready**. Raising the throttle past
the selected threshold shows **Motor on**. The shaded area in **Altitude history** marks the
motor run. [Set up motor detection](Configuration.md#motor-detection-with-a-switch-and-throttle).

| Switch on, throttle low | Throttle above the threshold |
| --- | --- |
| ![Motor ready with throttle below the threshold](images/motor-ready.png) | ![Motor on with a shaded band in altitude history](images/motor-on.png) |

### Review a flight

Enable logging, then open **Flight log** from the widget menu. The log shows the flight and motor
times separately. The altitude and vario graphs include the glide after the motor run. Choose
**Dashboard** to return to the instruments. [Flight log setup](Configuration.md#flight-log).

![SoarDeck flight log showing altitude and vario graphs after a motor-glider flight](images/flight-log.png)

The battery dialog, motor status and log images show earlier SoarDeck displays with example telemetry in the X20RS simulator. The current flight log also shows **LONGEST GLIDE**.

## 3. Instruments and optional speed readings

Select **Model image → Hidden** to use the picture area for instruments. To add speed, open **History / extra fields**.

| Setting | Source |
| --- | --- |
| Show pitot airspeed | **Pitot airspeed** from a pitot sensor |
| Show GPS ground speed | **GPS ground speed** from a GPS sensor |

The selected style determines which readings fit. GPS measures movement over the ground. A pitot sensor measures airspeed. SoarDeck does not calculate stall warnings, total-energy compensation or netto lift. Select **Lowest cell voltage** only if you have a measured value for the weakest cell.

## 4. Response, reference and sound

Zero altitude on the ground before using **Relative to zero**. In the illustrated sequence, the glider is 22 m above launch and climbing at 1.8 m/s. **Deck** shows maximum altitude and average climb below the current values. **Thermal** gives the average more room.

Start with **Vario scale ±5 m/s** or try **±1.5 m/s** for small gliders. Under **Advanced settings**, adjust **Display damping** and **Average period**. For sound, create **Model → Special functions → Play vario** in ETHOS and select the same VSpeed source and an activation switch. [Audio settings](Configuration.md#configure-native-vario-sound).

## 5. The 16 layouts

Each row shows the same style in four configurations. Click any image for the full-resolution simulator capture.

### Deck

| Sailplane with picture | Heron with picture |
| --- | --- |
| ![Deck sailplane](images/01-deck-sailplane-photo.png) | ![Deck Heron](images/02-deck-heron-photo.png) |

| Sailplane, instruments | Heron, instruments |
| --- | --- |
| ![Deck sailplane instruments](images/03-deck-sailplane-instruments.png) | ![Deck Heron instruments](images/04-deck-heron-instruments.png) |

### Classic

| Sailplane with picture | Heron with picture |
| --- | --- |
| ![Classic sailplane](images/05-classic-sailplane-photo.png) | ![Classic Heron](images/06-classic-heron-photo.png) |

| Sailplane, instruments | Heron, instruments |
| --- | --- |
| ![Classic sailplane instruments](images/07-classic-sailplane-instruments.png) | ![Classic Heron instruments](images/08-classic-heron-instruments.png) |

### Thermal

| Sailplane with picture | Heron with picture |
| --- | --- |
| ![Thermal sailplane](images/09-thermal-sailplane-photo.png) | ![Thermal Heron](images/10-thermal-heron-photo.png) |

| Sailplane, instruments | Heron, instruments |
| --- | --- |
| ![Thermal sailplane instruments](images/11-thermal-sailplane-instruments.png) | ![Thermal Heron instruments](images/12-thermal-heron-instruments.png) |

### Daylight

| Sailplane with picture | Heron with picture |
| --- | --- |
| ![Daylight sailplane](images/13-daylight-sailplane-photo.png) | ![Daylight Heron](images/14-daylight-heron-photo.png) |

| Sailplane, instruments | Heron, instruments |
| --- | --- |
| ![Daylight sailplane instruments](images/15-daylight-sailplane-instruments.png) | ![Daylight Heron instruments](images/16-daylight-heron-instruments.png) |

## Sensor references

- [ARCHER Plus GR8](https://www.frsky-rc.com/product/archer-plus-gr8/) and [VARI ADV](https://www.frsky-rc.com/product/vari-adv/) provide integrated and external barovario options.
- [FAS40 ADV](https://www.frsky-rc.com/product/fas40-adv/) and [Neuron II 60](https://www.frsky-rc.com/product/neuron-2-60/) are examples of sources for motor-battery measurements.
- [ASS-70](https://www.frsky-rc.com/product/ass-70/), [GPS ADV](https://www.frsky-rc.com/product/gps-adv/) and [FLVS ADV](https://www.frsky-rc.com/product/flvs-adv/) are examples of optional airspeed, ground speed and cell sensors.
- [ETHOS telemetry and calculated sensors](https://ethos-doc.frsky-rc.com/model-setup/telemetry/).

Use the exact product's manual for wiring, protocol and electrical limits. Sources with the same name can belong to different sensors.
