# Thread lists

One line per thread: number, name and on-screen colour. The colours are approximations, not official values.

| File | Contents |
|---|---|
| `dmc.csv` | DMC threads |
| `anchor.csv` | Anchor threads. The source has no names |
| `dmc_before_0.9.5.30.csv` | The DMC list used by old versions of Cstitch, needed to open their projects |

All three come from [Cstitch](https://github.com/kleintom/Cstitch). The current DMC list was updated by Simon Norberg.

**Keep the order.** When two threads match a colour equally well, the first one wins.

After a change, run this from `packages/stitch_engine`:

```
dart run tool/generate_threads.dart
```
