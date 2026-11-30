# Cooling: fan curves for 2× RX 7900 XTX in a Jonsbo D500

Both hosts are identical: ASUS ROG Crosshair X670E Hero (NCT6799D, `nct6775` driver), Sapphire 7900 XTX on top, MSI 7900 XTX below (x8/x8), AIO for the CPU. Fans are driven by [CoolerControl](https://gitlab.com/coolercontrol/coolercontrol).

## Fan layout

| Header | pwm | Fans | Role |
|---|---|---|---|
| CPU_FAN | pwm2 | AIO radiator | CPU package temp |
| CHA_FAN2 | pwm3 | 3 front intake on a splitter | max GPU junction |
| CHA_FAN3 | pwm4 | 1 bottom intake (blows up at the inner front edge) | max GPU junction |
| CHA_FAN4 | pwm5 | 1 rear exhaust | max GPU junction |
| AIO_PUMP | — | pump | fixed 100% |

The case fans follow the **max of the two GPU junction (hotspot) temps** (`temp2` of amdgpu hwmon), not the CPU.

## RPM vs duty (measured, CoolerControl stopped, manual pwm)

All case fans are the same model and linear over the whole range, ≈21 RPM per duty point:

| Duty | 40% | 50% | 60% | 70% | 80% | 90% | 100% |
|---|---|---|---|---|---|---|---|
| RPM | ~1150 | ~1355 | ~1580 | ~1780 | ~2000 | ~2210 | ~2425 |

Raw sweeps: [`data/raw/hostA-fan-sweep.txt`](../data/raw/hostA-fan-sweep.txt), [`data/raw/hostB-fan-sweep.txt`](../data/raw/hostB-fan-sweep.txt).

## Anti-beat detune

Neighbouring fans at the same RPM beat audibly (a slow "wow-wow" hum). Spreading the groups by 100–200 RPM turns it into even noise. Current scheme, from one common base curve:

| Group | Offset | Cap |
|---|---|---|
| front (3 fans) | base − 10 duty points | 84% |
| bottom | base | 94% |
| rear | base + 6 | 100% |

At 85 °C junction this gives ≈ 2100 / 2300 / 2430 RPM (gaps ~200 / ~130). Fans on one splitter cannot be detuned in software.

## Observed temperatures

- Short and agent-style requests: junction 70–87 °C.
- 4-minute load on both cards: max 85 °C.
- Long prefills (240K–1M tokens, 4–60 min) on 2 GPUs: hotspot of the top card 95–99 °C (power caps: Sapphire 305 W, MSI 261 W). Throttling starts around 100–105 °C; the limit is 110 °C. Not yet tried: replacing thermal pads, a custom GPU fan curve, a lower power cap.

## Pitfalls

- After a `coolercontrold` restart, wait several minutes before judging duty vs curve: it lags 10–20 s plus a 3 °C deviance, and readings taken right after a restart look wrong.
- `duty_maximum` on a Mix profile does not cap pwm; put the cap into the curve points instead.
- A 3-fan splitter on one CHA header is ~1.05 A at 100% against a 1 A header rating.
- `pwmN_enable` returns to 5 (BIOS Smart Fan) until CoolerControl assigns a curve.
- **Loud fans at idle are not always a curve problem.** Check the GPUs first (`gpu_busy_percent`, power, junction). In our case an idle Avalon server kept card 0 at 100 % / 126 W and junction 77 °C, so the front fans correctly sat at 66 % (~1750 RPM). After the workaround the card idles at 7–14 W, junction ~52 °C, front fans ~800 RPM. See Known issues in the [README](../README.md).
