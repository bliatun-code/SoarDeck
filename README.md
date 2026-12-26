# SoarDeck

Full-screen altitude, vario and flight instruments for sailplanes and motor gliders on FrSky ETHOS.

**SoarDeck 2026.12-v3** · Suite **26.12.3**

[Download the release ZIP](https://github.com/bliatun-code/SoarDeck/releases/download/soardeck-2026.12-v3/SoarDeck-2026.12-v3.zip) · [Release notes](https://github.com/bliatun-code/SoarDeck/releases/tag/soardeck-2026.12-v3) · [English setup](docs/Configuration.md) · [Norsk oppsett](docs/Konfigurasjon-norsk.md)

![Multiplex Heron in Deck view at 22 m, climbing at 1.8 m/s with 92% remaining](docs/images/02-deck-heron-photo.png)

The [screenshots](docs/images/README.md) come from the X20RS-EU simulator running ETHOS 26.2.1. Telemetry values are examples. The Heron above gets its 92% reading from **Percent sensor**. [See a partly charged pack with Smart Fuel](docs/Configuration.md#smart-fuel).

## Set up for your flight

- **Slope soaring.** Use [Height only](docs/Configuration.md#flight-and-motor-time) to start above or below launch. Choose a threshold from 1 to 200 m. For small models, try the ±1.5 m/s vario scale.
- **Motor gliders.** [Smart Fuel](docs/Configuration.md#smart-fuel) estimates remaining charge on a partly charged LiPo or LiHV pack and tracks consumption as you fly. New setups use Smart Fuel. Existing setups keep their chosen method.
- **Sensors.** Choose every telemetry sensor in one place, [Sensor setup](docs/Configuration.md#sensor-setup). **Suggest** fills empty fields. After a new sensor discovery, **Remap** also replaces links without deleting the widget. Suggestions are saved only when you confirm.
- **Alerts.** The alerts for low motor battery and low receiver voltage are on from the start. The default of 4.5 V suits a 5 V receiver supply. Set [RX voltage limit](docs/Configuration.md#alerts) for your own supply before flying.

<table>
<tr><td><img src="docs/images/soardeck-setup-sensors.png" alt="Sensor setup with altitude, vertical speed and receiver sensors chosen" width="400"><br><b>Sensor setup</b></td><td><img src="docs/images/soardeck-setup-alert.png" alt="Alerts with battery reserve and RX voltage limit" width="400"><br><b>Alerts</b></td></tr>
</table>

## Choose your instruments

**Deck** shows maximum altitude and time-weighted average climb below the live readings. **Thermal** brings the average to the foreground. **Classic** uses round gauges and **Daylight** has a light background. Show the model picture or give the whole area to instruments.

![Classic sailplane without a picture](docs/images/07-classic-sailplane-instruments.png)

In **Daylight**, the motor battery has a darker outline and terminal. With the picture hidden, look for the battery below the vario on the right.

![Heron at 92% charge in Daylight with the model picture hidden](docs/images/16-daylight-heron-instruments.png)

Add pitot airspeed, GPS ground speed and receiver readings if you have the sensors. Compare all 16 layouts in the [illustrated walkthrough](docs/Walkthrough.md) or [norsk bildeguide](docs/Bildeguide-norsk.md).

## Flight log

Review altitude, climb, sink and the longest continuous glide. Motor gliders also show motor time and can mark motor runs in the altitude history. The flight count stays with the model. Flight details last until a restart or model change. [Set up logging](docs/Configuration.md#flight-log) or [read an example flight log](docs/Walkthrough.md#review-a-flight).

## Install

1. Back up your models and the entire `/scripts/` folder, including the loose settings and counter files. Older versions may reject the new settings. [Check the rollback instructions](docs/Configuration.md#after-updating).
2. Download **SoarDeck-2026.12-v3.zip** from [Releases](https://github.com/bliatun-code/SoarDeck/releases/latest). Connect the radio's script storage in FrSky Suite.
3. Open **Lua library → Install Lua Scripts**, select the ZIP and click **Install scripts**.
4. Restart ETHOS. Keep an existing widget or add **SoarDeck** to a full-screen area.
5. Open **Configure widget**, select the model type and choose your sensors in **Sensor setup**. Check **RX voltage limit** under **Alerts** against your receiver supply. For a motor glider, enter the battery chemistry, cells and capacity. To show the tuning fields, enable **Advanced settings** and reopen Configure.

For manual installation, copy all six files from the ZIP to `/scripts/SoarDeck/`. The loader `main.lua` requires `deck.lua`. See `INSTALL.txt`.

## Compatibility

On ETHOS **26.2.1** you can review suggestions and remap sensors. On **1.6.8** you pick each sensor yourself on the same page. Check the readings and units on your model.

## Deck family

| App | Best suited to | Main instruments |
| --- | --- | --- |
| [VoltDeck](https://github.com/bliatun-code/VoltDeck) | Electric powered models | Flight-pack capacity, current, electrical power and motor telemetry. |
| [GasDeck](https://github.com/bliatun-code/GasDeck) | Gasoline powered models | Receiver batteries, engine RPM, temperatures and fuel. |
| [SoarDeck](https://github.com/bliatun-code/SoarDeck) | Sailplanes and motor gliders | Altitude, vario, history and motor-battery capacity when applicable. |

Each project has its own repository, illustrated guides and releases.

## License

[MIT license](LICENSE) · [Artwork and trademark notices](NOTICE.md)
