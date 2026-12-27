# Thread lists

One line per thread: number, name and on-screen colour. The colours are approximations, not official values.

| File | Contents |
|---|---|
| `dmc.csv` | 489 DMC threads |
| `anchor.csv` | 444 Anchor threads |
| `madeira.csv` | 369 Madeira threads (stranded cotton) |
| `cosmo.csv` | 500 Cosmo threads (size 25). The source has no names |
| `anchor_cstitch.csv` | The Anchor list of Cstitch. Only for opening its projects |
| `dmc_before_0.9.5.30.csv` | The DMC list of old versions of Cstitch. Only for opening their projects |

## Where they come from

- **DMC:** [Cstitch](https://github.com/kleintom/Cstitch), updated by Simon Norberg. Threads 01 to 35 come from [KXStitch](https://github.com/KDE/kxstitch), whose other DMC colours are the same as these.
- **Anchor:** [Embroiderly](https://github.com/embroidery-space/embroiderly). The list of Cstitch has no names, and about 50 of its colours are clearly wrong: 1043 is a very light green, but looks nearly black there.
- **Madeira:** Embroiderly too.
- **Cosmo:** [CosmoToRGB](https://github.com/tallcoleman/CosmoToRGB) by Ben Coleman, measured on the colour card of 2020.

Where Embroiderly and KXStitch disagree clearly about an Anchor or Madeira thread, a third colour decides: that of the DMC thread it replaces (Anchor, from [convertfloss](https://github.com/devfel/convertfloss)) or of the DMC thread with the same name (Madeira). If KXStitch is much nearer to it, its colour is used. White, black and ecru are KXStitch's too. Where Embroiderly gives several Madeira threads the same colour, all but the first are halfway between both programs.

Bizzilla finds a thread by its colour, so **no two threads of a brand may have the same one**. That's why Anchor 403 isn't quite black: 1050 is black in Cstitch projects.

**Keep the order.** When two threads match a colour equally well, the first one wins.

After a change, run this from `packages/stitch_engine`:

```
dart run tool/generate_threads.dart
```
