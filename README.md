# Break & Dish

English 8-ball for mobile, Godot 4.4. Miniclip is the reference for interaction and shot feel; original artwork and physics implementation. Target EPA International Rules.

## 0.2 practice build

Drag to aim, tap to aim, right-hand fine aiming wheel, left pull-to-shoot bar, top-right cue ball spin selector. Includes sliding/rolling friction, screw, follow, side-spin cushion response, rotating ball markings and pocket-drop transitions. Original high-resolution table illustration is inspired by Rasson Ironman with teal cloth and Dynaspheres English red/yellow balls. Exact table geometry and Miniclip physics still need playtesting and calibration. Full rules, online matches, final artwork and audio are not implemented.

Android APK builds via GitHub Actions on main. Open project.godot in Godot 4.4+ for local development.

## 0.3
Cached ball/shadow textures replace expensive repeated circle tessellation. Dirty rendering, render-rate fixed-step accumulator, collision early-outs and a 50 ms catch-up cap. Power bar travel equals visual handle travel; shared progressive launch curve, short forward cue stroke, finer aim. Physics tests cover power monotonicity, stopping and break contact. F3 toggles diagnostics on desktop. Miniclip's proprietary coefficients remain unknown; values are provisional.

## 0.4
Near-linear cue impulse, reduced maximum velocity, adjusted cloth and rebound parameters, cue drag direction disambiguation, absolute power bar (tap-to-shoot), premium original textured HUD and cue. Shot Lab gives an empty table; Stats shows shot power, total white-ball path in table lengths, shot duration and FPS. These are tuning instruments, not measured Miniclip reference values. The benchmark is a fixed mid-strength cue; Miniclip cue stats change force and spin.
