# UI Principles

## Resolution strategy

The interface should scale cleanly across native desktop resolutions. Layout should be driven by anchors, spacing tokens, and panel rules rather than a fixed low-resolution backbuffer.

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

## Priority order

1. motion clarity and safety
2. readable personality
3. RPG depth

If a UI idea harms the first priority, it should lose even if it is stylish.
