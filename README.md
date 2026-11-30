# B0Xaz

Roblox menu built with [B0XazUI](https://github.com/B0Xaz1/B0XazUI).

## Structure

```text
init.lua                 Entry point, remote module loader, and tab order
src/
  Window.lua             Window title, size, and visibility key
  Tabs/
    Movement.lua         Movement sections and controls
    Combat.lua           Combat sections and controls
    Visuals.lua          Visual sections and controls
    Games.lua            Reserved for later
```

Each tab module receives a shared `context` with `UI`, `Window`, and `Tabs`.
Keep tab-specific controls in their corresponding file; future feature modules
can be separated further as functionality grows.

## Running

Publish all files to GitHub before running: the entry point downloads its modules
rather than reading local files. `REPO` and `REF` at the top of `init.lua` must point
to the repository and branch containing those files. Currently `REF` targets the
working branch `arena/ffcb1ff9-b0xaz`; change it to `main` when deploying there.

Load `init.lua` from that same repository/ref with your existing loadstring pattern.
The UI library itself continues to load from `B0Xaz1/B0XazUI/main`.

Tabs appear in this order: Movement, Combat, Visuals, Games. Games is intentionally
empty for now. Right Shift toggles menu visibility.
