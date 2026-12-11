# Break & Dish

English 8-ball for mobile, Godot 4.4. Miniclip is the reference for interaction and shot feel; original artwork and physics implementation. Target EPA International Rules.

## 0.2 practice build

Drag to aim, tap to aim, right-hand fine aiming wheel, left pull-to-shoot bar, top-right cue ball spin selector. Includes sliding/rolling friction, screw, follow, side-spin cushion response, rotating ball markings and pocket-drop transitions. Original high-resolution table illustration is inspired by Rasson Ironman with teal cloth and Dynaspheres English red/yellow balls. Exact table geometry and Miniclip physics still need playtesting and calibration. Full rules, online matches, final artwork and audio are not implemented.

Android APK builds via GitHub Actions on main. Open project.godot in Godot 4.4+ for local development.

## 0.3
Cached ball/shadow textures replace expensive repeated circle tessellation. Dirty rendering, render-rate fixed-step accumulator, collision early-outs and a 50 ms catch-up cap. Power bar travel equals visual handle travel; shared progressive launch curve, short forward cue stroke, finer aim. Physics tests cover power monotonicity, stopping and break contact. F3 toggles diagnostics on desktop. Miniclip's proprietary coefficients remain unknown; values are provisional.

## 0.4
Near-linear cue impulse, reduced maximum velocity, adjusted cloth and rebound parameters, cue drag direction disambiguation, absolute power bar (tap-to-shoot), premium original textured HUD and cue. Shot Lab gives an empty table; Stats shows shot power, total white-ball path in table lengths, shot duration and FPS. These are tuning instruments, not measured Miniclip reference values. The benchmark is a fixed mid-strength cue; Miniclip cue stats change force and spin.

## 0.5 reference pass
Reference: Miniclip's official controls screenshot (851x343, cropped table). Approximate visual bounds: outer table width 608 px, cushion nose spacing 550 px, object-ball diameter 15–16 px; normalized ball diameter ~2.7–2.9% of playing length. The game uses 26.64/960=2.775% and retains the English smaller white. Outer table width now 1044/1440=72.5%, close to 608/851=71.4%; widescreen expands rather than letterboxing. Floating full-size spin ball, recessed animated return track, narrow matte Ironman-style rails, original artwork. Reference observation: a 5/10-force cue reportedly crosses the width five to six times at full power (TerryCaliendo.com, 2017); this is approximate and not a measured video trace. Added automated cross-table tests and actual Godot screenshot capture. Miniclip's animation/physics are proprietary, no exact parity claimed.

### Second internal visual review
Inspected actual captured 1440x720 Godot output after first pass. Corrected title clipping, replaced oversized handle with miniature moving cue, refined rail channel and pocket contrast, enhanced cloth illumination, rebuilt spin art at 1024px. Official screenshot and spin references: https://support.miniclip.com/hc/article_attachments/4406226110097 and https://support.miniclip.com/hc/article_attachments/35451960560401. These remain original art, not a pixel-identical clone. No current video frame-level comparison yet.

### Third internal pass: measured motion
Downloaded the public side-spin/topspin/backspin GIFs via a dedicated reference workflow, extracted candidate ball centres and isolated a stable 76-point side-spin sequence. A numerical fit on the sequence suggested rolling resistance of approximately 3.6 logical px/s² plus 0.139/s velocity-proportional damping, effective rolling cushion rebound 0.654. These parameters are based on the stable post-contact portion, not Miniclip source code. Reference force and cue stats are unknown, so launch curve exponent 1.8 is provisional. Added a direct trace regression and adjusted corner versus middle pocket artwork/capture, as well as delayed return animation. Fit from reference 41975201179665 (public Miniclip support animation), normalized width 492; analysis only, no external graphics included.

### Fourth internal pass — Ultimate Pool Pro15
Official Pro15 references (https://ultimatepoolshop.com/products/ultimate-pool-x-dynaspheres-official-pool-ball-set and https://www.homeleisuredirect.com/pool-table-accessories/pool-balls/ultimate_pool_dynasphere_english_pool_balls.html): numbered burgundy/ivory stripes 1–7, golden-yellow solids 9–15, black 8, ivory cue ball with dark rotor-style marks. Sizes 50.8 and 48 mm; relative masses 119 and 98 g. Original shader renders rotating material boundaries, projected number discs and training marks, with fixed lighting. Colours are visual approximations from product imagery, not a measured manufacturer colour specification. Cloth is darker blue-teal. Side controls anchor to wider screens; screenshot test added at 1656x720. No APK release yet.

### Fifth internal pass — colour and frame construction
Reworked cast-metal corner and side pocket inserts as flush rail shapes, removed screen-width background seams, added app icon and automated photo-colour sampling workflow. The official Ultimate Pool colour reference is CPBA Professional 820 signature teal (https://ultimatepoolshop.com/pages/ultimate-pool-cloth); Ironman and LiberWin-style play remain the requested equipment. Photo RGB is lighting dependent; no exact physical dye match claimed. Reference photos are used for analysis only and are not distributed.

### Sixth internal pass — measured palette correction
Reference colour workflow measured median material midtones: lineup teal #016988, burgundy #510e19, yellow #ec9601; official studio cloth #017377; installed table #01a7bd; official studio balls #7a1c1b and #ffc30e. Pass-four wide capture medians: #0c738c, #700712, #da9003. Adjusted resin shader to warmer burgundy and more luminous golden-yellow, and cloth to a slightly greener, brighter teal between studio and installed reference. Exact manufacturer catalogue dimensions and masses are 50.8/47.6 mm and 118.5/97.8 g (retailer figures rounded). RGB values represent photographed appearance, not certified colour specifications. No release until reviewed.

### Seventh internal pass — independent validation
Power track is drag-relative and taps no longer fire accidentally. New acceptance tests exercise all six pockets at three entry speeds, solid cushion contacts, both shooting gestures at five power settings, fine aim and spin selection. Independent holdout from a separate public Miniclip topspin GIF tests whether the fitted rolling model generalises. The source cue and angular state are unknown, so this is diagnostic rather than a claim of parity. Release criteria still require controlled reference shots at known force, independent pocket-jaw comparisons and physical Android frame pacing.

### Eighth internal pass — pocket geometry test correction
The seventh pass exposed eight failures for corner shots aimed from the 2:1 table diagonal (about 27 degrees), while all touch controls and middle pockets passed. Corrected the direct-entry fixture to use the actual corner-mouth bisector (45 degrees) and added an 84-case oblique jaw map with a containment gate. Oblique pot/rejection results remain diagnostic until corresponding reference footage is obtained; no geometry was silently widened to make the tests pass. Independent holdout runs before acceptance so its diagnostic is available even if a later gate fails.

### Ninth internal pass — physically valid pocket fixtures
Pass eight: all acceptance gates passed, but 68/84 oblique cases potted and the 15/75-degree fixtures were found to begin within the cushion exclusion area. Moved all oblique fixtures 125 logical pixels into the table and asserted legal playing bounds. Removed pocket capture before the jaw collision solver, so capture cannot bypass a same-step jaw contact. The independent topspin reference diagnostic returned RMSE 0.19726 of playing length compared with fitted reference 0.01055. This is a failed generalisation check under the assumed initial angular state; do not interpret the successful CI step as parity. Additional known-cue, known-force controlled recordings are required before claiming a physical match.

### Tenth internal pass — full-frame visual and motion review
Reviewed contact sheets of all four official spin animations, not just detected white candidates. Full-frame 800x370 control centres are about 9.5% and 90.5% of width; adjusted actual touch hitboxes and drawing to match, constrained by table return hardware. Added the yellow-to-red power indicator, sliding-out controls during movement, animated spin-ball expansion/retraction and hidden persistent power/aim labels in normal play. Full-frame review also invalidated the previous contiguous independent trace assumption because the cue ball passes through a crowded break layout and changes direction near another ball; split into separate local segments and add a backspin tail. These are approximate motion diagnostics, not a known-input full replay. No exact match or release claimed.

### English equipment refinements
Traditional ash English pool cue with spliced dark-wood butt, brass ferrule and chalked tip. The potted-ball return is now a recessed horizontal tray under the long cushion, not a vertical side channel. Balls roll into it in pot order; the cue ball is excluded. Side wheel moves closer to its measured reference position now that the vertical return is gone. These changes intentionally depart from Miniclip's US-table equipment. Screen recording calibration remains pending.
