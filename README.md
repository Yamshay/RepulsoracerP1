# Repulsoracer P1  /  Test 05

Testing is solo free driving with four timed sectors. Pilot’s Journey, Single Race and Time Trial are placeholders. All four racers share one handling model and collision envelope so you can compare the shape, animation and sound on the same racing line.

| Circuit | Length | Suggested first test |
| --- | ---: | --- |
| Meridian | 6.57 km | Drive the banked Orbit and the tighter linked esses on Medium beam and Balanced vanes. |
| Caldera Reach | 8.91 km | Carry speed over the volcanic ridge, then use boost on the long exit. |
| Boreal Sound | 7.67 km | Try the tighter inlets and changes of camber around the offshore generators. |

The venues share a starting and pit complex, the opening pair of turns and the final hairpin. Each has its own middle layout, elevation profile, lighting and landscape. Lengths are horizontal centreline measurements. The hover frame follows grade and camber. These slopes affect how you see the road, without added gravity or a hidden cornering bonus. Neutral steering holds your heading once the pod settles.

| Racer | Identification | Listen for |
| --- | --- | --- |
| Stratus | White and cyan, enclosed canopy | High five-pulse scream over twin turbines |
| Viridian | Green and brass, open cockpit | Deep growl with a slower beat |
| Kestrel | Vermilion with canted fins | Choppy, bright rotary pulse |
| Vesper | Violet, twin outboard bypass ducts | Smooth, layered harmonics |

## First launch on Windows

1. Extract the whole Windows ZIP. Keep **Repulsoracer P1.exe** and **Repulsoracer P1.pck** together. Double-click the EXE.
2. Connect an 8BitDo Ultimate 2C by USB data cable or paired Windows receiver. Press a button to select it. During a run, press Start or Esc to see the device name and controls. If missing, use Win+R and enter joy.cpl to check Windows recognition.
3. Select **Testing**. Use the D-pad or arrow keys to highlight Circuit or Racer and Left / Right to change it. Highlight Start session and press A or Enter. Mouse clicks also work. The two halves of a selection row cycle the options in opposite directions.
4. Hold RT or W and cross the timing gate. Use the upper middle display to plan braking. The arrows show direction. The speed is a suggested target in km/h. Check NEXT in linked turns.
5. Keep Medium beam and Balanced vanes for the first run. Hold boost on a straight as soon as some pressure has built. If you miss a turn, ease back toward the road. Press Y or R to stop, repair and recenter.

## Controls

| Action | Xbox layout | Keyboard |
| --- | --- | --- |
| Navigate / adjust menus | D-pad | Up / Down, Left / Right |
| Select / back | A / B | Enter / Esc |
| Throttle | RT | W or Up |
| Progressive brake | LT | S or Down (full) |
| Steer | Left stick | A / D or Left / Right |
| Tighter / wider vanes | LB / RB | Q / E |
| Hold turbo | A | Shift |
| Hold vent | X | Ctrl |
| Air brake | B | Space |
| Reset and repair | Y | R |
| Beam tighter / looser | D-pad left / right | 1 Tight, 2 Medium, 3 Loose |
| Switch racer while paused | D-pad up | Tab |
| Look around | Right stick | J / L to orbit, I / K to tilt |
| Center camera | Click right stick | C |
| Return to menu while paused | View / Back | Home |
| Pause / resume | Start | Esc, P or F1 |
| Quit while paused | | End |

F11 toggles fullscreen, F3 shows FPS and M mutes. F4 swaps native Forward+ with 2× MSAA, glow, ambient occlusion and longer shadows for Eco at 75% 3D resolution with reduced effects. Focus loss while moving pauses play. Orbit speed, automatic camera return, display quality, fullscreen, sound, the FPS display and initial beam are adjustable in Settings. Auto return starts after 0.8 seconds of rest. Use the right stick while driving or stopped. Pause freezes the view. Home ends the drive and clears timing. Settings stay in memory until you quit. Changing the circuit can pause briefly as the scenery is generated.

## How the turbines work

Watch VANE in the lower right. TO shows the requested setting while moving. Tap multiple times to queue steps or change your mind mid-shift. Each step takes 0.25 seconds. The centre number shows the last configuration reached. The five lights show progress. Listen for a valve latch and a change in pitch. Both nozzles move together and briefly flash amber. The blue arc on the left of the instrument shows available boost and the amber arc on the right shows heat. At 50 m/s (180 km/h) or faster the starting rates are as follows.

| Vane | Steering gain vs Balanced | Duct drag in m/s² | Charge per second | Seconds from cool and full to damage |
| --- | ---: | ---: | ---: | ---: |
| 1 Tightest | +14% | 18 | 11% | 19.2 |
| 2 Tight | +7.5% | 12 | 7.5% | 24.4 |
| 3 Balanced | reference | 7 | 4.5% | 35.7 |
| 4 Open | −4.5% | 3 | 2.2% | 62.5 |
| 5 Widest | −9% | 0 | 0% | 111.1 |

Drag also acts under throttle. Lift to feel it most clearly. Collection slows at lower speeds and stops at rest. Vane 5 closes the collection ducts. It still retains heat at full pressure.

- A full reservoir lasts four seconds. Hold for 0.72 seconds to reach full boost. Thrust rises with the exhaust and layered sound. A short tap gives a small response. Releasing stops thrust immediately and fades the remaining light and sound over 0.28 seconds. Use any fraction. Release to stop spending. Normal collection resumes when possible.
- Venting dumps 34% per second without thrust or extra braking. Vent wins over turbo. Either brake and the pit limiter suppress turbo. Boost can run without throttle. Holding a discharge action at empty prevents charge pulses until you release it.
- Heat builds only at full pressure. At 75% heat the warning appears. At 100% heat you lose 2.5 shared health points per second. Spend or vent to stop heating. Residual heat cools gradually. Widening the vanes only slows the buildup.
- SHARED HP covers the entire pod. Heavy wall hits reduce thrust temporarily. Damage lowers available power. Repair starts after three seconds without a damaging event. Reset clears pressure, heat and damage, selects Balanced and invalidates the current timed lap. Beam selection stays the same.

## Playtest laps

1. **Brakes and handling.** Squeeze LT at quarter, half, then full travel on the main straight. Watch BRK and THR for independent movement. Ease off LT as you steer into T1. Compare with a tap of B on the next lap. Air braking allows more rotation and slip. Straight braking opens both engine panels. Steering right deploys the right panel more strongly and retracts the left one. Try the opposite direction too. Check whether you can modulate the last part of the stop.
2. **Meridian, Orbit and the esses.** Try tightening on lift-off, then widen before accelerating. Compare Tight, Medium and Loose beam through T11–13. Look for the left–right–left bank and the follow-through of the cockpit. Check the sightline to the next apex.
   On the long Orbit corner, maintain a strong turn and see whether the extra bank builds naturally. Short turns normally peak around 30 degrees. Sustained high lateral loads can reach 40 degrees after about three seconds.
3. **Heat and speed.** Try 1 to collect, 5 to run fast and a short boost on the hairpin exit. Fill again, wait for the warning, then vent. Try venting only a little to see how quickly pressure returns. Listen for twin pulses under load, the change in pitch on lift, servo sweep, air brake and pressure release.
4. **Track limits.** Use the narrow segmented edge and watch the short dark shoulder. Running wide adds drag. Low physical rails protect the elevated deck. A hard collision costs speed, damages the pod and invalidates the lap. There is no automatic return to the racing line. Reset is available if you get turned around.
5. **Pit route.** Keep right on the straight before the final hairpin. Slow early to about 200 km/h and look for amber lines branching right under PIT IN. Steer fully to the right of the illuminated divider, then straighten up before the line. The limiter caps speed at 144 km/h at the line. You still have to steer through the tight right bend about 96 metres ahead. Release some throttle if needed. Follow the amber edges past the garages, turn right at the far end and merge left when the lane opens into T2. Watch for the limiter releasing at EXIT / MERGE. The pit crossing clears the timer, and both affected laps are excluded from records. There is no pit service in this build. To stay on the main circuit, pass left of the divider and continue to the hairpin.

6. **Camera and sound.** Use the right stick to orbit at rest, then check the return while moving. Compare the same straight in all four racers. Listen for each vane step, the change in sustained engine pitch, and the difference between tapping and holding turbo.

Please report controller mode, beam and vane settings, corner number, approximate speed and which inputs you were holding. Especially useful feedback includes trigger sensitivity, cable movement, brake sounds, heat workload, exit acceleration, visibility of the pit merge and any stutters with resolution and F4 mode.

## Development

Use standard Godot 4.5.1 for Windows x86_64. Import project.godot, wait for the scan and press F5. The main scene generates the track, vehicle and stereo audio at runtime. F8 stops the game. For a release use matching export templates, choose Windows Desktop and select a writable destination. Include the Godot licence and third-party notices.

- **setup.gd** contains the tuning constants. Vane arrays run from index 0 (1 Tightest) through 4 (5 Widest). Speeds in the physics loop are m/s. PIT_KMH is km/h.
- **flight.gd** runs at 120 Hz. It manages pressure, motion, shared damage, recovery and timing. The damage entry point receives a region for future component damage. The track coordinates measure progress and detect boundaries. Steering turns the craft in world space. There is no reverse throttle.
- **menu.gd** manages session selection. **circuit.gd** defines tangent arcs, sectors, grid positions, pit curve and protected edges. **world.gd** constructs track and facilities. **pod.gd** animates the vehicle. **main.gd**, **hud.gd** and **sound.gd** manage input and camera, telemetry and audio respectively.

Run these commands in the project folder with Godot on PATH or substitute the full console executable path.

```
godot --headless --script tests/lap.gd
godot --headless --script tests/systems.gd
godot --headless --script tests/input.gd
godot --headless --script tests/matrix.gd
godot --headless --script tests/audio.gd
godot --headless --script tests/clearance.gd
godot --fullscreen --audio-driver Dummy --script tests/benchmark.gd
```

Append -- --eco to the benchmark for lower graphics. Use -- --caldera or -- --boreal for the additional venues. It uses 80 warm-up frames and four simulation ticks per rendered frame. It measures accelerated scripted rendering. Controller events in the input test are simulated. Check physical travel, feel, sound and sustained performance separately.
