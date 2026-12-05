# Boxbox

A tiny F1 car that lives on your desktop. It drives along your Dock, stops for pit stops, gets radio calls from its race engineer, and goes flat out on DRS when you ask it to.

Made with Godot 4 for [Hack Club Playground](https://playground.hackclub.com), following the "Build a desktop pet in Godot" guide and then adding a lot more on top.

Play it on itch.io: https://airman380.itch.io/boxbox

![Boxbox driving along the Dock](boxbox_drive.gif)

## Controls

| Input | What it does |
|---|---|
| Click | Little hop |
| Double click or Space | DRS boost (double speed for 3 seconds) |
| P | Pit stop |
| M | Mute |
| Hover | Car slows down |
| Two-finger swipe or scroll over the car | Change speed |
| Drag and let go | Throw it |
| Right-click | Pit wall menu |

The pit wall menu has: pit stop, DRS boost, chase mode (follows your mouse), change livery, rival car, F1 live timing, copy best lap, and quit.

## Features

- Drives along the bottom of the screen and turns around at the edges
- Random pit stops, with a recorded "Box box" radio call
- Lap timer, with the best lap saved between sessions
- Clock and car state shown under the car
- Random radio messages, read out with text to speech
- Engine sound that follows the speed, and a tyre screech at the edges
- Tyre smoke when thrown or on DRS
- Falls back onto the Dock when you drop it
- Livery colour shader
- A second rival car in its own window
- Clicks pass through the empty space around the car

## Running it

Mac: open the `.dmg`, drag Boxbox into Applications, then right-click it and choose Open. The app is not signed by Apple, so macOS asks once.

Windows: run `BoxBox.exe`. If SmartScreen shows up, click More info, then Run anyway. The Windows build has not been tested yet.

For a better race engineer voice on Mac, download a Premium English voice in System Settings > Accessibility > Spoken Content > System Voice > Manage Voices.

## Running from source

1. Install [Godot 4.7](https://godotengine.org)
2. Clone this repo and open `project.godot`
3. Press Cmd+B (Mac) or F5 (Windows/Linux)

The main code is in `car.gd`.

## AI use

Little bit to help in sub elements of debugging :) 

## Credits

- Built by Aditya Jain
- Guide: Hack Club Playground, "Build a desktop pet in Godot"
- Engine: Godot
