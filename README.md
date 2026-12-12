# B0Xaz

Roblox menu built with [B0XazUI](https://github.com/B0Xaz1/B0XazUI).

## Structure

```text
init.lua                 Entry point, remote module loader, and tab order
src/
  Window.lua             Window title, size, and visibility key
  Features/
    Movement.lua         Movement behavior, input, respawns, and cleanup
    FreeCam.lua          Free camera, input capture, and camera restoration
    Float.lua            Vertical height hold and Q/E controls
    Fly.lua              Upright flight, velocity, and input lifecycle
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
- Infinite Jump uses jump requests, including while airborne.
- Dash moves forward over approximately 0.15 seconds, with a 0.5-second cooldown.
  It sweeps the root part volume for collidable obstacles and stops short of them.
- Respawns reattach automatically. Destroying/reloading the menu disconnects the
  backend and restores the captured Humanoid settings and original gravity.
- Free Cam has a default-on enable switch. F6 (rebindable) enters/exits without
  changing that switch. Turning the switch off immediately exits and disables it.
  WASD moves, Q/E (or Ctrl/Space) moves down/up, and holding right mouse looks
  around. The speed slider updates live. Avatar movement input, sprint, dash, and
  infinite jump are suppressed during free cam; the avatar is not anchored.
  Exiting restores the saved camera and explicitly unlocks/shows the mouse.
  A three-frame post-camera release pass handles late mouse-lock updates, and
  releasing RMB after exit repeats that pass. Death, respawn, camera
  replacement, focus loss, and menu unload also exit free cam.
- Float uses a vertical-only AlignPosition to hold the activation height while
  leaving horizontal movement free. Q descends and E ascends at 20 studs/second;
  releasing the keys holds the new height. Root-volume sweeps check vertical
  obstacles. It pauses for Free Cam or Fly, seated/dead/anchored characters, and rebuilds
  on respawn if still enabled. Disable/unload removes its constraints.
- Fly uses a default-on enable switch and rebindable F key to enter/exit flight.
  Forward/backward movement follows the camera look direction, including pitch:
  look up/down while holding W/S to ascend/descend. WASD is captured directly
  during flight, without relying on Humanoid movement in PlatformStand.
  Strafing stays horizontal; Q/E
  (or Ctrl/Space) also moves down/up. The avatar stays upright. Releasing movement
  engages a position hold at the stopping point, rather than allowing idle falls.
  Fly Speed applies live; diagonal input is normalized, and collisions stay enabled.
  Float pauses while flying; sprint, dash, and infinite jump are suppressed.
  Disabling, death/respawn, focus loss, unload, or entering Free Cam stops flight,
  removes the constraints, and restores PlatformStand/AutoRotate. Reentry requires
  pressing the flight key again, not merely leaving Free Cam.
- Wall Walk is implemented as first-pass wall-plane traversal (details below).

These are client-side controls; server-enforced movement rules may override them.

### Roblox test checklist

Runtime testing requires Roblox; syntax checks alone cannot validate physics.

1. Adjust the three base sliders; verify speed, jump height, and falling behavior.
2. Test sprint in Hold and Toggle modes and rebind its key. Verify the enable
   switch gates both modes.
3. Type in chat and switch window focus while holding sprint; it should not stick.
4. Enable Infinite Jump and request jumps while airborne; disable and retest.
5. Dash using its button and rebound key. Check the distance slider, cooldown,
   walls/corners, and seated/dead characters.
6. Respawn and verify settings reapply. Re-run the loader or close the window and
   verify there are no duplicate handlers and the previous settings are restored.

Mock lifecycle/state tests: run `lua tests/Movement.spec.lua` with Lua 5.3 (or a
compatible interpreter such as Fengari). They cover defaults, slider callbacks,
sprint modes, respawns, and cleanup, not Roblox physics.

Free Cam test: verify F6 does nothing when disabled; enable and enter, move/look,
adjust speed, and press F6 again. Repeat with a rebound key. Check disabling while
active, typing/chat, focus loss, respawn, and unload restore camera/mouse behavior.

Float test: enable while falling, walk horizontally, hold/release Q/E, and check
floors/ceilings, chat/focus loss, Free Cam transitions, respawn, and disable/unload.
Mock tests: `lua tests/Float.spec.lua` and `lua tests/FreeCam.spec.lua` cover
constraint/input lifecycle and mouse-unlock regressions; actual physics and camera
script interactions still need Roblox testing.

Fly test: verify the enable switch gates F and rebind the key. Enter/exit on the
ground and in the air. Test WASD, Q/E, Ctrl/Space, idle hover, diagonal speed, live
speed adjustment, and walls. Verify Float/Free Cam transitions, chat, focus loss,
respawn, and unload leave no flight constraints or stuck character state.
`lua tests/Fly.spec.lua` checks lifecycle and movement-vector calculations in mocks;
actual Humanoid control behavior and collisions still require Roblox testing.

Flight input transitions: WASD passes through to Roblox's walking controller while
also driving flight. Holding a direction across the flight key preserves walking
input on exit. Keys already held when entering flight are sampled on activation.
This preserves physically held input; releasing a key still stops movement.
On flight exit a temporary post-controller walking handoff reapplies only WASD
keys physically held at exit, until each is released. This handles PlayerModule
losing held-key state across PlatformStand. Reentry, chat, focus loss, respawn,
and unload cancel the handoff; no synthetic key events are used.
The walking handoff also runs on PreSimulation, and its render pass runs after
normal character updates. Held keys are captured before flight actions unbind;
flight itself polls physical key state each simulation step rather than depending
on Begin/Cancel events for a key held continuously across both transitions.

Free Cam also samples held movement keys on entry and every camera update.
On exit it bridges physically held WASD into normal walking, using both physics
and post-character updates until release. The avatar remains stationary during
Free Cam. Chat, focus loss, respawn, reentry, and unload cancel this handoff.
Free Cam now passes WASD Begin/End through to the default walking controller
instead of sinking them. Avatar movement is zeroed separately at the end of the
render pipeline and before physics, preserving controller state for the exit.

## No Clip

Base Movement includes an off-by-default No Clip switch and mode dropdown:
- **Player Collisions** disables CanCollide on the local character's BaseParts,
  including accessory parts. Newly added parts are handled before physics.
- **Part Collisions** leaves the character unchanged and disables nearby world
  BaseParts within 8 studs of the root, excluding player/NPC characters. Parts
  leaving the radius are restored; this avoids disabling the entire map.

Both modes are client-side and do not affect Terrain. Player mode can pass through
floors. Part mode uses five downward footprint probes to preserve supporting
floors/slopes and restores previously disabled parts when they become support.
Collision applies to whole parts: a single part serving as both floor and wall
is preserved when supporting you.
Use Float/Fly if you need to stay airborne. Switching mode, disabling, death,
respawn, or unloading restores the parts changed by this module. Originally
non-collidable parts stay non-collidable. Server rules may override local changes.

Run `lua tests/NoClip.spec.lua` for mock scope/restoration tests. In Roblox test
both modes on walls/floors, switching while enabled, movement away from parts,
respawn, and unload. Collision/streaming behavior requires in-game verification.

## VFly

Vehicle section: default-on enable switch, rebindable V key, and speed slider.
Sit in a VehicleSeat (driver seat), then press V to enter/exit. WASD flies relative
to the camera, including forward/backward camera pitch; only Q/E provides manual vertical
input. Space is intercepted without ascending or jumping out of the seat. Idle engages position hold. The vehicle keeps its initial orientation.
Existing vehicle controllers are not removed, and collisions remain unchanged.

Requires a client-controllable, unanchored seat assembly. Custom cars with a plain
Seat, multiple disconnected assemblies, server-owned physics, or strong custom
controllers may need game-specific support. Leaving the seat, death, Free Cam,
focus loss, disabling, or unload removes all VFly-created constraints. No automatic
reentry after respawn/seat changes. In-game physics/ownership testing is required.
Mock smoke test: `lua tests/VehicleFly.spec.lua`.

## Combat

`src/Tabs/Combat.lua` creates 17 controls, tracked in `context.Controls.Combat`:
- Aiming: Aimbot, Aim Assist, Target Lock, Aim Keybind (right mouse), Hold/Toggle activation, Aim Field of
  View (0–500 px), and Aim Smoothing (0–100).
- Aiming also includes grouped X/Y prediction sliders (0–1, step 0.001, default 0).
- Targeting: Team/Visibility/Friend checks (on by default), Target Range
  (0–5000 studs), Target Priority, and Target Part Selector.

Aimbot, Aim Assist, and Target Lock default off. The UI stays separate from the backend in `src/Features/Combat.lua`.
Use the aim key in the selected Hold/Toggle mode to activate enabled aiming modes.
Run `lua tests/CombatUI.spec.lua` to check controls/grouping and absence of callbacks.

Combat backend behavior:
- Target selection applies team, friend, visibility, range, part, and priority
  settings. FOV is a pixel radius from the mouse cursor, using viewport/screen coordinates. Torso supports R6 Torso
  and R15 UpperTorso. Unknown/failed friendship lookups exclude targets until a
  successful lookup; friendship results refresh periodically.
- Aimbot/Target Lock use smoothing (zero snaps). Aim Assist alone enforces gentle
  smoothing. Target Lock retains a valid target while the aim key is held; losing
  eligibility reacquires. Prediction X leads horizontal X/Z velocity, Y leads
  vertical velocity; values are seconds.
- Chat/key capture, Free Cam, and focus loss suspend combat. Respawn/unload clears
  locks. No target is selected outside the configured aim FOV.

Roblox testing required: exercise checks individually, both priorities, R6/R15
parts, key rebinds, lock reacquisition, smoothing/prediction, target changes, chat/focus, respawn, and unload.
Syntax/UI tests do not validate in-game aiming or weapon behavior.

Aim Activation defaults to Hold. In Toggle mode, right mouse starts/stops aiming without
changing feature switches. Mode/feature changes, rebinding, chat, focus loss,
respawn, Free Cam, and unload clear toggled aiming.

Aim defaults: right mouse button, Hold mode, Aimbot off. Mouse defaults are
normalized to the library mouse-binding fields so Hold and Toggle both work.

Prediction X/Y are now inside the Aiming section rather than a separate section.

Mouse Lock and the Aim Method selector have been removed. Aiming uses camera
control only; no scripted mouse movement functions are required.

## Wall Walk

Enable and walk toward a collidable wall within 4 studs. The character rotates
with its feet toward the wall; W/S climbs/descends and A/D traverses sideways.
Idle holds against gravity. Space jumps away with a short reattach cooldown.
Movement uses the current Humanoid walking/sprint speed. Global gravity and map
collision are unchanged. Surface loss or disabling restores normal character
PlatformStand/AutoRotate. Death, respawn, focus loss, and unload clean up.

Fly, Free Cam, Float, VFly, and No Clip take priority; Wall Walk cannot attach
while those modes conflict. Dash/Infinite Jump are suppressed while attached.
Surface probes attempt concave wall/ceiling transitions and convex ledge wrapping.
Forward direction is transported across surface changes, including upside down.
R6 leg length is included in stand-off distance; R15 uses HipHeight, plus a small
clearance margin. The character Animate walk/run asset is played while traversing
when available, and its track is removed on detach. Custom rigs without a usable
animation asset will not get the walking animation. Camera controls remain Roblox
defaults and are not rolled with the avatar. Server-enforced physics or custom controllers may override constraints.
Test in Roblox on flat walls, slopes, wall edges, Space detachment, sprint,
mode changes, respawn, and unload. In-game physics validation is still required.

Wall Walk corner transitions use capped velocity toward a new contact point
instead of teleporting the root; turning is interpolated with an angular-speed
limit. Wall controls climb world-up; floor/ceiling controls follow projected
camera heading and screen-right. The body faces movement and retains its heading
when idle. The clearance margin is reduced to keep feet closer to the surface. Complex meshes, thin surfaces, and tight gaps need in-game testing; the
lifecycle smoke test does not validate contact geometry or animation playback.

The revised Wall Walk transition/ceiling controls still require Roblox playtesting;
syntax/lifecycle tests do not establish smooth physics or camera ergonomics.

## Visuals ESP

`src/Tabs/Visuals.lua` stores controls in `context.Controls.Visuals`:
- Enable ESP (off), ESP Range (0–5000 studs, default 1000).
- Exclude Team and Exclude Friends (on by default).
- Child toggles: Boxes, Corners, Name, Health, Distance, Highlight (all off).
- Independent ESP Color and Highlight Color pickers.

Rendering is implemented separately in `src/Features/ESP.lua`. The master toggle
controls all children; all features start off. Team/friend/range filters are shared.
Boxes and corner boxes use projected character bounds. Name, numeric health,
health bar, and distance stack above the box. Highlights use AlwaysOnTop depth.
Use Team Colors overrides both ESP/Highlight colors using the Team object color
or, if no Team is assigned, the player TeamColor (including neutral players). Settings apply live. Friend lookup is cached,
refreshed, and fails closed while pending/unavailable. Player respawns rebuild
Adornee/bounds automatically; leaving/unloading destroys owned overlays.
The renderer uses Roblox GUI instances, not the executor Drawing API.
Run `lua tests/VisualsUI.spec.lua` to verify UI controls and defaults.

ESP testing: verify each child separately and combined; range, exclusions, team
changes, neutral/custom colors, friend lookup, health changes, respawns, players
leaving, master disable, near-camera clipping, and unload. Roblox limits may cap
visible Highlights in large servers. Bounds include accessories/tools and may be
larger than the body. Syntax/UI/lifecycle tests do not validate visual placement.
`lua tests/ESP.spec.lua` checks empty-player/missing-camera handling and cleanup.

Automatic shooting/Triggerbot, its keybind, and its delay slider are removed.
Combat no longer activates/deactivates equipped Tools.

## Click Teleport

Movement has an off-by-default Click Teleport switch and rebindable modifier
(default Left Ctrl). Hold the modifier and left-click a surface, up to
5000 studs from the camera. The destination includes R6/R15 standing clearance,
preserves upright heading, checks character bounds for collidable BasePart
obstacles, and clears velocity. There is a 0.25-second input cooldown.

Processed GUI clicks, typing, and keybind capture are ignored. Seated/dead/anchored
characters cannot teleport. Exit Fly, Float, Wall Walk, VFly, and Free Cam first.
This is client-side; server movement validation can reject/revert it. Bounding-box
checks are conservative for accessories/meshes and do not fully validate Terrain
clearance. Test real destinations, slopes, low ceilings, UI clicks, and respawns
in Roblox. Mock test: `lua tests/ClickTeleport.spec.lua` (guards/cleanup only).

Hold either Shift key for a +50 studs/second boost in Free Cam, Fly, and VFly,
added to that mode's speed slider. Float gains +50 on Q/E vertical speed and
horizontal WalkSpeed, replacing rather than stacking its normal sprint bonus.
Release Shift to return to the base speed; idle hover stays stationary. Left
Shift is recommended because Right Shift is also the menu visibility shortcut.
Float's vertical target lead cap is increased so it can reach the boosted speed.


## Combat visual feedback

Aim Visuals has off-by-default Show Aim FOV and Target Indicator switches.
The FOV circle follows the mouse cursor, with radius matching Aim Field of
View. It can be shown while aiming is inactive for tuning. Target Indicator uses
an independent red Highlight and a small red dot above the current target's head;
it does not require ESP. Only a target actively selected by Combat is marked,
not merely a retained candidate. Release aim/lose target/focus/respawn to clear.
`src/Features/CombatVisuals.lua` owns rendering and unload cleanup.
`lua tests/CombatVisuals.spec.lua` checks radius/state/cleanup in mocks; in-game
visual placement and interaction with ESP highlights still require Roblox testing.

Aim Visuals now groups FOV Size (Radius), FOV Circle Color, and FOV Transparency.
Size reuses the existing AimFOV value (0–500 px), changing the displayed radius
and actual targeting radius together. Transparency is 0% opaque to 100% invisible,
default 20%. Color/transparency update live and do not alter target selection.

Click Teleport now accepts walls and undersides as well as floors/slopes. Wall
placement offsets the upright character along the surface normal using its
projected bounds, while keeping the obstruction check. It does not attach you to
the surface: normal gravity resumes, so a wall destination may lead to falling.

Combat's Closest to Mouse priority and FOV eligibility use mouse position rather
than viewport center. The circle accounts for its actual overlay origin (the library ignores GUI inset). Closest to Player
still ranks by world distance among eligible targets. Aim Visuals includes live
FOV Thickness (1–10 px, default 1). Mock tests cover cursor-following with a
nonzero GUI inset and live thickness. Wall teleport geometry and actual target
selection still require in-game verification.

Combat camera aim now runs at Last+2 render priority, with feedback at Last+3,
after standard camera/character updates. Target ranking uses the raw cursor with
WorldToViewportPoint. The IgnoreGuiInset FOV overlay uses cursor minus its actual
AbsolutePosition, not a hard-coded top-bar subtraction. The cursor only selects
the target: aiming still rotates camera LookVector toward the predicted target,
with Aim Smoothing controlling convergence to screen center. No mouse input is
synthesized. Custom games can still override camera behavior and need testing.

Combat feedback uses its own sibling ScreenGui with IgnoreGuiInset and (where
supported) ScreenInsets.None, with no menu UIScale/layout ancestors. FOV center is
mapped from the mouse into that canvas using its actual origin and dimensions.
The entire dedicated ScreenGui is destroyed on unload. This isolates cursor
alignment from library GUI layout and device safe-area settings.

Cursor alignment follow-up: Combat and its FOV overlay now use LocalPlayer:GetMouse()
X/Y directly. The circle uses pixel offsets without canvas normalization or inset
subtraction. This replaces the previous GetMouseLocation conversion after an
in-game screenshot showed a persistent vertical offset. Verify in Roblox; mock
coordinate tests alone cannot establish the runtime's cursor origin.

FOV positioning now uses an explicit zero-anchor rectangle: top-left equals raw
GetMouseLocation minus overlay origin minus radius, and size equals twice radius.
This supersedes the legacy Mouse.X/Y experiment. Regression tests verify that the
computed circle center remains on the cursor at radii 10/50/200/500, including a
nonzero overlay origin. Actual pointer alignment still needs in-game verification.
