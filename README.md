# SoarDeck

Full-screen altitude, vario and flight instruments for sailplanes and motor gliders on FrSky ETHOS.

**SoarDeck 2026.12-v1** · Suite **26.12.1**

[Download the release ZIP](https://github.com/bliatun-code/SoarDeck/releases/download/soardeck-2026.12-v1/SoarDeck-2026.12-v1.zip) · [English setup](docs/Configuration.md) · [Norsk oppsett](docs/Konfigurasjon-norsk.md)

![Deck with Multiplex Heron](docs/images/02-deck-heron-photo.png)

## Set up for your flight

- **Slope soaring.** Use [Height only](docs/Configuration.md#flight-and-motor-time) to start above or below launch. Choose a threshold from 1 to 200 m. For small models, try the ±1.5 m/s vario scale.
- **Motor gliders.** [Smart Fuel](docs/Configuration.md#smart-fuel) estimates remaining charge on a partly charged LiPo or LiHV pack and tracks consumption as you fly. New setups use Smart Fuel. Existing setups keep their chosen method.
- **Changed sensors.** After ETHOS discovers the sensors, use [Remap sensors](docs/Configuration.md#sensor-setup) to replace or remove links without deleting the widget.

## Choose your instruments

**Deck** shows maximum altitude and time-weighted average climb below the live readings. **Thermal** brings the average to the foreground. **Classic** uses round gauges and **Daylight** has a light background. Show the model picture or give the whole area to instruments.

![Classic sailplane without a picture](docs/images/07-classic-sailplane-instruments.png)

Add pitot airspeed, GPS ground speed and receiver readings if you have the sensors. The [illustrated walkthrough](docs/Walkthrough.md) and [Norwegian guide](docs/Bildeguide-norsk.md) show all 16 layouts with example telemetry from the ETHOS simulator.

## Flight log

Review altitude, climb, sink and the longest continuous glide. Motor gliders also show motor time and can mark motor runs in the altitude history. The flight count stays with the model. Flight details last until a restart or model change. [Set up logging](docs/Configuration.md#flight-log).

## Install

1. Back up your models and the entire `/scripts/` folder, including the loose settings and counter files. Older versions may reject the new settings. [Check the rollback instructions](docs/Configuration.md#after-updating).
2. Download **SoarDeck-2026.12-v1.zip** from [Releases](https://github.com/bliatun-code/SoarDeck/releases/latest). Connect the radio's script storage in FrSky Suite.
3. Open **Lua library → Install Lua Scripts**, select the ZIP and click **Install scripts**.
4. Restart ETHOS. Keep an existing widget or add **SoarDeck** to a full-screen area.
5. Open **Configure widget**, select the model type and check your sensors. For a motor glider, enter the battery chemistry, cells and capacity. To show the tuning fields, enable **Advanced settings** and reopen Configure.

For manual installation, copy all six files from the ZIP to `/scripts/SoarDeck/`. The loader `main.lua` requires `deck.lua`. See `INSTALL.txt`.

## Compatibility

On ETHOS **26.2.1** you can review suggestions and remap sensors. On **1.6.8** use the manual source fields. Check the readings and units on your model.

## Deck family

| App | Best suited to | Main instruments |
| --- | --- | --- |
| [VoltDeck](https://github.com/bliatun-code/VoltDeck) | Electric powered models | Flight-pack capacity, current, electrical power and motor telemetry. |
| [GasDeck](https://github.com/bliatun-code/GasDeck) | Gasoline powered models | Receiver batteries, engine RPM, temperatures and fuel. |
| [SoarDeck](https://github.com/bliatun-code/SoarDeck) | Sailplanes and motor gliders | Altitude, vario, history and motor-battery capacity when applicable. |

Each project has its own repository, illustrated guides and releases.

## License

[MIT license](LICENSE) · [Artwork and trademark notices](NOTICE.md)
