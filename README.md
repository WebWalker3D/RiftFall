# Riftfall

**Copyright © 2026 Blaine Bouvier**  
**CPAL-1.0** · Single-player · Godot 4.6.2 · Windows · macOS · Linux

Riftfall is an original first-person action game set on an industrial island under a burning eclipse. Drive through four districts, dodge hunters in the streets, or take on successive waves in the Crucible.

[Play](#play) · [Screenshots](#screenshots) · [Controls](#controls) · [Development](#development)

![Riftfall title screen overlooking the city under a solar eclipse](docs/screenshots/title.webp)

## Screenshots

These scenes were captured in Riftfall 0.2.0 on Ultra at 1600 × 900. The capture script stages the encounters and drives the car using the regular game controls.

<table>
  <tr>
    <td width="50%">
      <a href="docs/screenshots/port-zero.webp"><img src="docs/screenshots/port-zero.webp" alt="Three hunters close in on the player at a neon-lit intersection in Port Zero"></a>
      <strong>Freemode</strong> · Hunters in Port Zero
    </td>
    <td width="50%">
      <a href="docs/screenshots/vesper-gt.webp"><img src="docs/screenshots/vesper-gt.webp" alt="The Vesper GT boosts past traffic at 185 km/h on the wet streets of Foundry"></a>
      <strong>Driving</strong> · Vesper GT in Foundry
    </td>
  </tr>
  <tr>
    <td width="50%">
      <a href="docs/screenshots/city-map.webp"><img src="docs/screenshots/city-map.webp" alt="City map with four districts, contract rewards and a cyan route to Rift Hunt"></a>
      <strong>City map</strong> · Route to Rift Hunt
    </td>
    <td width="50%">
      <a href="docs/screenshots/crucible.webp"><img src="docs/screenshots/crucible.webp" alt="A charging hound, a champion and hovering sentinels attack in the two-level arena"></a>
      <strong>Arena</strong> · Wave two in the Crucible
    </td>
  </tr>
</table>

## Play

Download the archive for your computer, extract the whole ZIP and open the game inside the Riftfall folder. The release builds include the engine, game data and editable source.

| Platform | Download | Open |
| --- | --- | --- |
| Windows x64 | [Windows ZIP](https://github.com/WebWalker3D/RiftFall/releases/latest/download/Riftfall-Windows-x86_64.zip) | `Riftfall.exe` |
| macOS on Apple Silicon or Intel | [Universal Mac ZIP](https://github.com/WebWalker3D/RiftFall/releases/latest/download/Riftfall-macOS-universal.zip) | `Riftfall.app` |
| Linux x86-64 | [Linux ZIP](https://github.com/WebWalker3D/RiftFall/releases/latest/download/Riftfall-Linux-x86_64.zip) | `Riftfall.x86_64` |

The Windows executable is unsigned. The macOS app is ad hoc signed and has no Apple notarization. Either platform may display a warning on first launch. [Release notes and SHA-256 checksums](https://github.com/WebWalker3D/RiftFall/releases/latest) are available on GitHub.

Use a keyboard and mouse. If your Linux archive manager removed the executable permission, run `chmod +x Riftfall.x86_64` in the extracted folder.

### Graphics

Change **Graphics** under **Settings** from the title screen or pause menu. Changes apply immediately.

| Preset | Rendering |
| --- | --- |
| Low | Reduced resolution with wet surfaces and neon lighting. Skips rain, dynamic sun shadows and ambient occlusion to reduce GPU load. |
| High (default) | Sharpened upscaling, directional shadows, ambient occlusion, rain in Freemode and hot embers in the Crucible. |
| Ultra | Native resolution, screen-space reflections, longer shadow range and denser rain. |

Look above the northern and southern avenues for moving elevated trains. In Foundry, the reactor vanes turn behind the illuminated rings. The dashboard radar and city map show the same aerial view. Cyan chevrons on the full map mark jump pads.

### Run from source

In the editable project, open `project.godot` with Godot 4.6.2 and press F5. To launch from a fresh source directory in a terminal, run these commands.

```sh
godot --headless --import
godot
```

### Mouse and touchpad

Hold any combination of movement keys while looking, firing, jumping or dashing. While driving, use the mouse to orbit the car as you steer and accelerate. Mouse sensitivity applies in both views.

On GNOME laptops, **Disable While Typing** can suppress touchpad motion before it reaches the game. For simultaneous touchpad and keyboard play, run `./Riftfall-touchpad.sh` from the extracted Linux archive. The optional launcher temporarily turns that preference off across the desktop while Riftfall runs. It restores the previous setting on exit, including after a game crash. The regular executable leaves desktop settings alone.

If the launcher itself is forcibly killed or power is lost, GNOME may keep the temporary setting. To re-enable suppression, run `gsettings set org.gnome.desktop.peripherals.touchpad disable-while-typing true`.

### Freemode

Walk toward the red Vesper GT on your right and press **E**. Drive straight north to the first orange marker and press **F** to start Night Run. Press **M** to view the island, select a contract or mark a destination. Right-click to clear a waypoint. Follow the cyan route on the minimap. The arrow points where you're facing, and north stays at the top.

| Contract | Goal | Reward |
| --- | --- | ---: |
| Night Run | Pass six checkpoints in a vehicle within 65 seconds | $1,400 |
| Rift Hunt | Destroy eight hunters within 90 seconds | $1,800 |
| Blackout | Survive 35 seconds at maximum heat | $1,600 |
| Hot Cargo | Reach the northwest delivery point in a vehicle within 45 seconds | $1,200 |

Taking vehicles, firing in public, damaging traffic or hitting courier robots raises heat. A higher heat level draws more hunters. Keep moving and avoid new incidents to cool down. Green plus signs mark refit stations, where $500 restores health and shield and tops up both limited energy reserves. The city is 440 meters on each side, with 14 main streets, skywalks, 50 jump pads and a waterfront boundary. Buildings are exterior scenery. Cars use arcade handling.

### Arena

Survive increasingly large waves in a two-level arena. Use the cyan pads to reach the catwalks. Chain eliminations within 3.5 seconds to increase your multiplier, up to 5×. Every fifth consecutive elimination activates six seconds of Overdrive with 75% extra damage. A dash briefly blocks incoming damage. Watch for the flash as a hunter prepares to charge or release plasma.

Green crosses restore health, orange shield icons restore armor, and purple bars supply energy. Defeated hunters can leave short-lived pickups. Persistent supply points regenerate. The Pulse is always available.

### Controls

| Input | On foot | In a vehicle |
| --- | --- | --- |
| W A S D | Move and strafe | Accelerate, steer and reverse |
| Mouse | Look and aim | Orbit chase camera |
| Left mouse | Fire, hold to repeat | |
| 1 / 2 / 3 or wheel | Pulse / Scatter / Lance | |
| Space | Jump, press again in the air to double jump | Handbrake |
| Shift | Dash, also available on right mouse | Boost while accelerating |
| E | Enter a nearby vehicle | Exit |
| F | Start or cancel a job, or pay for a refit | Same |
| M | Freemode city map | Same |
| Esc / F11 | Pause or go back / Toggle fullscreen | Same |

Cash, completed job count, best arena score and settings persist in `user://riftfall.cfg`. On a standard Linux install the file is under `~/.local/share/godot/app_userdata/Riftfall/`. Positions, active contracts and waves reset when you leave a session.

## Development

The release archive includes the editable project under `source/`. The initial session and menus live in `main.gd` and `ui/interface.gd`. The shared simulation is in `game.gd`. The directories `stage/`, `world/`, `actors/` and `traffic/` contain the player and arena, city, hunter logic and vehicles. Geometry is generated at runtime.

* `./tools/test.sh` runs street and pad clearance, driving, 33 hunter scenarios, arena combat, simultaneous keyboard and mouse input, Freemode integration, graphics preset changes and effect cleanup. The tests use a temporary profile. Mission tests move the player between locations and shorten some timers.
* `godot --audio-driver Dummy --fixed-fps 60 --script tools/capture.gd -- --verify` renders screenshots under `/tmp/rift-*.png` on a graphical desktop. Add `--resolution 1600x900` before `--script` and `--gallery` after `--verify` for the staged Ultra gallery.
* `godot --audio-driver Dummy --fixed-fps 60 --script tools/atlas.gd -- --bake` regenerates the aerial map after city geometry changes. Run `godot --headless --import` afterward.
* `./tools/package.sh all` exports all three platforms, a source ZIP and `SHA256SUMS` into `build/`. Use `windows`, `macos` or `linux` for a single target. With no argument the script builds Linux. It requires Bash, Python 3, Godot 4.6.2 and the matching official export templates. You can also select the Windows, macOS or Linux preset in Godot’s Export dialog.
* The **Test desktop release** workflow launches both game modes without graphics on Windows, Apple Silicon, Intel Mac and Linux runners. Run it manually from GitHub Actions with the published version tag.
* `./build/Riftfall.x86_64 -- --verify --smoke` runs a temporary startup check through the title, driving and arena scenes, then exits.
* Art prompts and generation details are in [ART.md](ART.md). All assets needed to play are included. Regenerating the music or city signs is optional. The audio generator uses Python, NumPy and FFmpeg. The sign generator uses Pillow and the included fonts.

## License

Riftfall's original source and game assets are available under the Common Public Attribution License 1.0. See [LICENSE](LICENSE) for the full terms and the attribution notice in Exhibit B. The game displays Blaine Bouvier's copyright notice at launch. See [NOTICE.txt](NOTICE.txt) for the separate Godot and font notices. No external account or server is required.
