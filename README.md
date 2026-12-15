# Repulsoracer P1  /  Meridian Test 03

Solo time trial on the 6.447 km clockwise Meridian circuit. Two turbine engines tow the cockpit. Manage their shared pressure reservoir, keep the pod aligned and carry speed through four sectors.

## First launch on Windows

1. Extract the whole Windows ZIP. Keep **Repulsoracer P1.exe** and **Repulsoracer P1.pck** together. Double-click the EXE.
2. Connect an 8BitDo Ultimate 2C by USB data cable or paired Windows receiver. Press a button to select it. Press Start or Esc to see the device name and controls. If missing, use Win+R and enter joy.cpl to check Windows recognition.
3. Resume, hold RT or W and cross the timing gate. Use the upper middle display to plan braking. The arrows show direction. The speed is a suggested target in km/h. Check NEXT in linked turns.
4. Keep Medium beam and Balanced vanes for the first run. Tap boost on a straight as soon as some pressure has built. If you miss a turn, ease back toward the road. Press Y or R to stop, repair and recenter.

## Controls

| Action | Xbox layout | Keyboard |
| --- | --- | --- |
| Throttle | RT | W or Up |
| Progressive brake | LT | S or Down (full) |
| Steer | Left stick | A / D or Left / Right |
| Tighter / wider vanes | LB / RB | Q / E |
| Hold turbo | A | Shift |
| Hold vent | X | Ctrl |
| Air brake | B | Space |
| Reset and repair | Y | R |
| Beam tighter / looser | D-pad left / right | 1 Tight, 2 Medium, 3 Loose |
| Request or cancel next pit entry | D-pad up | F |
| Pause / resume | Start | Esc, P or F1 |
| Quit while paused | | End |

F11 toggles fullscreen, F3 shows FPS and M mutes. F4 swaps native Forward+ with 2× MSAA, glow, ambient occlusion and longer shadows for Eco at 75% 3D resolution with reduced effects. Focus loss while moving pauses play. Lap records and settings last for this session.

## How the turbines work

Watch VANE in the lower right. TO shows the requested setting while moving. Tap multiple times to queue steps or change your mind mid-shift. Each step takes 0.5 seconds. The two nozzles widen together. At 50 m/s (180 km/h) or faster the starting rates are as follows.

| Vane | Duct drag in m/s² | Charge per second | Seconds from cool and full to damage |
| --- | ---: | ---: | ---: |
| 1 Tightest | 18 | 11% | 11.8 |
| 2 Tight | 12 | 7.5% | 15.4 |
| 3 Balanced | 7 | 4.5% | 20 |
| 4 Open | 3 | 2.2% | 27.8 |
| 5 Widest | 0 | 0% | 40 |

Drag also acts under throttle. Lift to feel it most clearly. Collection slows at lower speeds and stops at rest. Vane 5 closes the collection ducts. It still retains heat at full pressure.

- A full reservoir delivers four seconds of boost. Use any fraction. Release to stop spending. Normal collection resumes when possible.
- Venting dumps 34% per second without thrust or extra braking. Vent wins over turbo. Either brake and the pit limiter suppress turbo. Boost can run without throttle. Holding a discharge action at empty prevents charge pulses until you release it.
- Heat builds only at full pressure. At 75% heat the warning appears. At 100% heat you lose five shared health points per second. Spend or vent to stop heating. Residual heat cools gradually. Widening the vanes only slows the buildup.
- SHARED HP covers the entire pod. Heavy wall hits reduce thrust temporarily. Damage lowers available power. Repair starts after three seconds without a damaging event. Reset clears pressure, heat and damage, selects Balanced and invalidates the current timed lap. Beam selection stays the same.

## Playtest laps

1. **Brakes and handling.** Squeeze LT at quarter, half, then full travel on the main straight. Watch BRK and THR for independent movement. Ease off LT as you steer into T1. Compare with a tap of B on the next lap. Air braking allows more rotation and slip. Check whether you can modulate the last part of the stop.
2. **Orbit and the esses.** Try tightening on lift-off, then widen before accelerating. Compare Tight, Medium and Loose beam through T11–13. Look for the left–right–left bank and the follow-through of the cockpit. Check the sightline to the next apex.
3. **Heat and speed.** Try 1 to collect, 5 to run fast and a short boost on the hairpin exit. Fill again, wait for the warning, then vent. Try venting only a little to see how quickly pressure returns. Listen for twin pulses under load, the change in pitch on lift, servo sweep, air brake and pressure release.
4. **Track limits.** The two-metre edge band is usable. The centre of the pod beyond the stripe enters runoff with increasing drag. Going a full collision radius beyond it shows WIDE and voids the lap. The outer apron helps steer you back. Rails protect facilities and selected outside corners. Time resumes on the next clean crossing.
5. **Pit route.** Request before the end of the esses. ARMED confirms it. Tap again to cancel before the entry. The guide automatically slows the pod and takes the amber lane before T14. Keep holding throttle. Steering is guided, speed is limited to 144 km/h and you may still brake or vent. The lane passes the garages and timing line and releases steering after T1. Prepare for the following left. Both the in-lap and out-lap are excluded from records. Reset inside the pits keeps you there. There is no pit service yet.

Please report controller mode, beam and vane settings, corner number, approximate speed and which inputs you were holding. Especially useful feedback includes trigger sensitivity, cable movement, brake sounds, heat workload, exit acceleration, visibility of the pit merge and any stutters with resolution and F4 mode.

## Development

Use standard Godot 4.5.1 for Windows x86_64. Import project.godot, wait for the scan and press F5. The main scene generates the track, vehicle and stereo audio at runtime. F8 stops the game. For a release use matching export templates, choose Windows Desktop and select a writable destination. Include the Godot licence and third-party notices.

- **setup.gd** contains the tuning constants. Vane arrays run from index 0 (1 Tightest) through 4 (5 Widest). Speeds in the physics loop are m/s. PIT_KMH is km/h.
- **flight.gd** runs at 120 Hz. It manages pressure, motion, shared damage, recovery and timing. The damage entry point receives a region for future component damage. The guide constrains forward progress. There is no reverse.
- **circuit.gd** defines tangent arcs, sectors, grid positions, pit curve and protected edges. **world.gd** constructs track and facilities. **pod.gd** animates the vehicle. **main.gd**, **hud.gd** and **sound.gd** manage input and camera, telemetry and audio respectively.

Run these commands in the project folder with Godot on PATH or substitute the full console executable path.

```
godot --headless --script tests/lap.gd
godot --headless --script tests/systems.gd
godot --headless --script tests/input.gd
godot --headless --script tests/audio.gd
godot --headless --script tests/clearance.gd
godot --fullscreen --audio-driver Dummy --script tests/benchmark.gd
```

Append -- --eco to the benchmark for lower graphics. It uses 80 warm-up frames and four simulation ticks per rendered frame. It measures accelerated scripted rendering. Controller events in the input test are simulated. Check physical travel, feel, sound and sustained performance separately.
