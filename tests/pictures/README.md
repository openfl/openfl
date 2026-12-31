# Pictures of whole scenes

Each class in `src/scenes` draws a scene of 200 by 150 pixels, and `pictures` has what AIR 32 draws of it. The test draws the scenes on the stage and compares: a pixel differs if AIR has no such color there or next to it. `src/Scenes.hx` says how much of a scene may differ, and why.

- **To look at the differences:** a scene that fails leaves AIR's picture, OpenFL's and the difference, side by side, in `bin/differences`, or at the end of the page in a browser. With `-Dkeep-pictures`, all scenes do.
- **To test each renderer:** `lime test neko`, `lime test neko -Dcairo`, `lime test html5` and `lime test html5 -Dcanvas`.
- **To add a scene:** write its class, with code alone and nothing that is random or takes the time, and add it to `src/Scenes.hx`.
- **To make its picture:** run `haxelib run hxp build.hx -Dtarget=swf -Dmake-pictures` with AIR 32 as Lime's `AIR_SDK`. It draws the scenes that have no picture. Look at the picture before you add it. To make one again, delete it first.
- **If AIR and OpenFL differ in what they draw:** don't widen the bounds. Give the fault a scene of its own and name it in `faults`. The test tells when it is mended.
