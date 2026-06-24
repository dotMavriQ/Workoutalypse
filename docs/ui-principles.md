# UI Principles

## Resolution strategy

The interface should scale cleanly across native desktop resolutions. Layout should be driven by anchors, spacing tokens, and panel rules rather than a fixed low-resolution backbuffer.

## Theme direction

The UI should feel like a classic console RPG conversation and battle interface without directly copying any specific game's assets. The current direction is:

- dark navy window fills with bright double-border framing
- warm paper-colored text over cool blue surfaces
- a licensed original retro font for all shell-facing UI text
- strong box hierarchy before decorative illustration

This keeps the shell readable, nostalgic, and legally clean.

## Battle composition

The battle view has four durable regions:

1. enemy and battle-read space at the top
2. player vitals at the lower left
3. command space at the lower right
4. a central prompt layer for motion resolution

The prompt layer can take focus without destroying battle context.

The battle view should also surface:

- health as immediate meters, not only text
- active command state
- current prompt motion and outcome tiers
- recent combat resolution without hiding the current prompt
- live tension read context from the calibration profile

## Early presentation strategy

Before the project has authored sprites, the shell should still present a readable scene using:

- procedural silhouettes and staging shapes
- motion glyphs for compress / expand / hold
- stronger panel hierarchy and accent colors

That keeps the vertical slice legible and reviewable without forcing premature asset-pipeline work.

## Priority order

1. motion clarity and safety
2. readable personality
3. RPG depth

If a UI idea harms the first priority, it should lose even if it is stylish.
