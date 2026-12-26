# Changelog

## 2026.12-v3 - 2026-12-26

- Choose every telemetry sensor in one place, Sensor setup. **Suggest** and **Remap** fill the same fields, and their suggestions are saved only when you confirm.
- New alert for low receiver voltage, on by default at 4.5 V. Set **RX voltage limit** for your receiver supply.
- Menu names now match VoltDeck and GasDeck. **Model / appearance** is split into **Model** and **Appearance**, **Model image** is now **Image source**, **Audio / alerts** is **Alerts**, **Low motor battery** is **Low battery alert** and **Alert repeat** is **Repeat interval**.
- Fixed a Lua error when saving remapped sensors in models with many sensors.
- Existing models keep their sensors and settings. A changed RX limit, or **Low RX voltage alert** turned off, is saved in a new format that 2026.12-v2 cannot read. See [After updating](docs/Configuration.md#after-updating).

## 2026.12-v2 - 2026-12-20

- Daylight now uses a darker outline and terminal for the motor battery, both with the model picture and with the picture hidden.
- On smaller full-screen displays, Classic, Thermal and Daylight keep all four edges of the battery outline visible.

## 2026.12-v1 - 2026-12-20

- Start on a slope with **Height only**. Choose a height and direction relative to launch. Automatic also supports a two-second motor trigger. A telemetry gap after **End flight** no longer rearms the timer.
- New motor-glider setups use **Smart Fuel** for LiPo or LiHV. Enter chemistry, cells and capacity on first setup. Existing battery selections are preserved.
- Check partially charged batteries with adjustable start warnings. Smart Fuel can use the lower estimate after a large discrepancy and resume after temporary counter or current loss. A falling counter still requires a separate check.
- Use **Remap sensors** after rediscovery in ETHOS. See missing, offline, stale or incompatible sources in Configure. SoarDeck retries failed setup copies.
- Choose **±1.5 m/s** for small models. Deck shows maximum altitude and average climb. Thermal gives the average more room. Flight log records the longest continuous glide.
- Back up models and scripts before updating. Earlier versions cannot read all new settings.

## 2026.11-v5 - 2026-11-16

- New setting **Flight start** (Configure widget → Flight / motor): **Manual** works as before; **Automatic** starts the flight when the motor runs or the model is 15 m above zero. It applies when no **Flight active switch** is selected.
- With the flight log on and Manual start, SoarDeck reminds you with **START FLIGHT TO LOG** when the model flies and no flight has been started.
- A copy of the setup is kept beside the model. If the setup is empty, for example after the widget was removed and added again, it is restored automatically. A source that no longer exists is left empty, and the screen tells you to check the sources.
- Uses less memory while flying: about 45 to 60 KB less with a full altitude history, measured in the simulator. The screen looks the same on the same ETHOS version.

## 2026.11-v4 - 2026-11-13

- Every sensor choice is saved, also **Throttle source**. Before, the last sources could be lost when many were selected.
- Settings saved by earlier versions are read correctly. If sources ended up in the wrong place after updating from 2026.11-v1 to 2026.11-v3, select them again in Sensor setup.
- Opening the widget menu or one of its dialogs no longer keeps SoarDeck in memory after you switch to a model without it.
- Settings are saved in a new format. Back up the model before returning to 2026.11-v3: that version cannot read them and clears the SoarDeck setup when the model is saved.

## 2026.11-v3 - 2026-11-13

- Review flight time, altitude, climb and sink in the flight log. Motor gliders also show motor time and battery readings.
- Use a switch and throttle to show when the motor is ready and mark motor runs in the altitude history.
- The battery check now explains what to verify when approval is blocked. New setups default to 3S / 2200 mAh and enable the low motor battery alert.
- SoarDeck loads only for models that use it and frees its memory when you switch to another model. The flight count stays saved; last-flight details are cleared at the switch.
- Configure widget opens with the everyday settings. Turn on **Advanced settings** and reopen Configure to change damping, timeouts and motor and log thresholds.
- Less background work while another screen is shown. The package now has two Lua files: `main.lua` loads `deck.lua`. Copy both for manual installation.
- The flight-log update prepared as 2026.11-v2 was not released separately; it is included here.

## 2026.11-v1 - 2026-11-04

- Sensor setup helps you select altitude, vario, speed and radio-link sensors.
- Choose Motor glider to include motor-battery sensors. Review and confirm before saving.
- Improved handling of saved sensor selections.

## 2026.10-v2 - 2026-10-30

- Battery checks use a default 0.30 A idle-current floor, adjustable to 1.50 A in 0.10 A steps under Motor battery. The capacity-dependent limit and existing qualification checks remain.
- Existing widgets receive the new setting without changing previous selections. Changing the floor requires a fresh battery check.
- Instruments require a widget area matching the actual LCD dimensions. Split areas show a setup notice; full-screen operation resumes automatically. Missing LCD metadata is retried at a bounded rate.

## 2026.10-v1

First stable SoarDeck release: four instrument styles, dynamic sailplane/motor-glider and picture/instrument layouts, altitude and vario history, native ETHOS vario-audio setup, and guarded motor-energy display. Includes battery acceptance across model reconnects and a bounded confirmation reading period.
