# Repulsoracer P1

Repository for tracking the design of the Repulsoracer game.

**Meridian · Test 02** is a solo time trial on a 6.447 km elevated circuit. The two engines bank under lateral thrust. The cockpit follows on a slower spring and the cables stretch across the gap. Braking and managing the swing affect the exit.

## Run the Windows build

Extract the whole Windows ZIP. Keep **Repulsoracer P1.exe** and **Repulsoracer P1.pck** together. Double-click the executable and hold RT or W to launch. The first gate starts the timer. Press Esc or Start for the controls and the most recent split in each sector. Press Q while paused to quit.

## Open the project in Godot

1. Extract the source or clone the repository. Use the standard Godot 4.5.1 editor for Windows x86_64.
2. In Project Manager, click Import and choose project.godot. Open the project, wait for the scan and press F5. The main scene builds the 3D world and generates the engine audio at launch. The editor scene initially contains a single node.
3. Use F8 to stop. To build a release, install matching export templates, choose Project → Export → Windows Desktop and select a writable destination. Transfer the Godot license and third-party notices with any Windows build.

## Controls

Connect the 8BitDo Ultimate 2C using a USB data cable or the paired receiver in Windows mode. Press a button to select it if multiple pads are present. Check the device name in the pause panel. While unpaused, slowly squeeze each trigger. THR and BRK should rise independently from zero to full. If input is missing, check Windows Game Controllers with Win+R and joy.cpl.

| Action | Xbox layout | Keyboard |
| --- | --- | --- |
| Thrust for both engines | RT | W or Up |
| Brake | LT | S or Down |
| Steer | Left stick | A / D or arrows |
| Air brake | B | Space |
| Reset and repair | Y | R |
| Beam | LB / RB | 1 Tight, 2 Medium, 3 Loose |
| Pause or resume | Start | Esc, P or F1 |

F11 toggles fullscreen. F3 shows FPS. F4 switches between native 2× MSAA with glow, ambient occlusion and longer shadows, and Eco at 75% 3D resolution with those effects reduced or disabled. M mutes sound. Losing focus while moving pauses the game.

## First few laps

Start on Medium. The turn display gives a target speed and an approximate braking cue. Amber NEXT shows the direction, distance and target km/h of a closely following turn. Give yourself a little extra room on the first lap. The pod has some assistance returning to the course heading. Ease out of the brake while turning and add power as the cockpit settles.

| Sector | Where to focus |
| --- | --- |
| 1 · Spine | Use the main straight to build speed. Lift early for the tight opening right and be ready for the following left. |
| 2 · Orbit | Hold a steady bank through the long left around the observation tower. Prepare to turn right before leaving the loop. |
| 3 · Esses | Set up the left, right, left transitions at turns 11–13. A small lift before the last bend can save a large correction on exit. |
| 4 · Hairpin | Use the 565 m approach to straighten the pod before braking for turn 14. Compare the normal brake with a brief air brake tap. Exit speed carries down the 1.35 km main straight. |

A light brush makes sparks. Continuous rubbing adds drag. Heavy impacts disrupt the pod and reduce thrust until it recovers. Hull repair starts after three seconds without a hard hit. Reset stops the pod in the middle of the track, repairs it and invalidates an active lap. Cross the gate to start a fresh timed lap. During a lap the pause screen shows the latest recorded time for each sector, so compare complete sets just after the finish. Times and settings are session only.

Run a flying lap per beam setting. Tight has less stagger and settles fastest. Loose turns in more readily and leaves the cockpit swinging for longer. Switching mid-lap is allowed. The best time combines all modes.

Please report your device and trigger behaviour, beam setting, corner number, speed and inputs. Especially useful feedback includes whether the engines obscure the track, whether the cockpit follows naturally through the esses, how early you can hear the air brake and wind, whether a clean exit beats sliding, and any stutters with the resolution and F4 setting.

## Development

The handling model uses a guide along the track, independent engine and travel headings, and a damped trailing mass. Forward motion follows the course and there is no reverse. This prototype focuses on driving one pod.

- **setup.gd** holds the beam profiles, roll limits, response times, camera, braking and damage tuning.
- **circuit.gd** defines the clockwise centreline, tangent arcs and sectors. **flight.gd** handles the fixed 120 Hz movement and timing.
- **world.gd**, **mesh.gd**, **pod.gd** and the shaders build the city and racing machine. **sound.gd** synthesises and mixes eleven stereo voices.
- **main.gd** coordinates input and the camera. **hud.gd** draws the race display.

Run the following in the project folder with Godot on PATH, or replace godot with the editor console executable's full path.

```
godot --headless --script tests/lap.gd
godot --headless --script tests/input.gd
godot --headless --script tests/audio.gd
godot --headless --script tests/clearance.gd
godot --fullscreen --audio-driver Dummy --script tests/benchmark.gd
```

The rendering benchmark uses a scripted lap, 80 warm-up frames and four simulation ticks per rendered frame. Append -- --eco for the lower graphics setting. It measures frame delivery during an accelerated simulation. Test actual play separately.
