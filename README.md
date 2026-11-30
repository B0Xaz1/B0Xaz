# B0Xaz

Roblox menu built with [B0XazUI](https://github.com/B0Xaz1/B0XazUI).

## Structure

```text
init.lua                 Entry point, remote module loader, and tab order
src/
  Window.lua             Window title, size, and visibility key
  Features/
    Movement.lua         Movement behavior, input, respawns, and cleanup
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

## Movement behavior

- WalkSpeed, JumpPower, and Gravity apply immediately and stay applied while the
  menu is loaded. The UI defaults are applied on startup (16, 50, and 196.2).
- JumpPower enables `Humanoid.UseJumpPower` so it also works in JumpHeight games.
- Sprint Speed is an **additive boost**: WalkSpeed 16 + Sprint Speed 16 = 32.
  The Sprint checkbox is an enable switch, on by default. The assigned key either
  toggles sprint internally or activates it while held, depending on Activation
  Mode. Key presses never change the checkbox; switching it off disables sprint
  and clears the active key state.
- Auto Sprint activates the boost while moving, without holding a key. It does not
  stack another boost on top of manual sprint. The Sprint enable switch also gates
  Auto Sprint.
- Infinite Jump uses jump requests, including while airborne.
- Dash moves forward over approximately 0.15 seconds, with a 0.5-second cooldown.
  It sweeps the root part volume for collidable obstacles and stops short of them.
- Respawns reattach automatically. Destroying/reloading the menu disconnects the
  backend and restores the captured Humanoid settings and original gravity.
- Wall Walk, Float, Fly, and Free Cam remain UI-only.

These are client-side controls; server-enforced movement rules may override them.

### Roblox test checklist

Runtime testing requires Roblox; syntax checks alone cannot validate physics.

1. Adjust the three base sliders; verify speed, jump height, and falling behavior.
2. Test sprint in Hold and Toggle modes, rebind its key, and test Auto Sprint.
   Verify sprint adds only one boost, including when multiple modes are active.
3. Type in chat and switch window focus while holding sprint; it should not stick.
4. Enable Infinite Jump and request jumps while airborne; disable and retest.
5. Dash using its button and rebound key. Check the distance slider, cooldown,
   walls/corners, and seated/dead characters.
6. Respawn and verify settings reapply. Re-run the loader or close the window and
   verify there are no duplicate handlers and the previous settings are restored.

Mock lifecycle/state tests: run `lua tests/Movement.spec.lua` with Lua 5.3 (or a
compatible interpreter such as Fengari). They cover defaults, slider callbacks,
sprint modes, non-stacking boosts, respawns, and cleanup, not Roblox physics.
