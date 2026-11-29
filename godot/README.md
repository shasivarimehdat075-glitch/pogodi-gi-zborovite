# SM GAMES 3D WORLD — Godot 4

This is the new 3D game project, kept separate from the existing Android application while the migration is developed and tested.

## First playable prototype

Jet Ski Racing 3D currently contains:
- Procedurally built ocean course and coastal scenery
- Player jet-ski model built from 3D meshes
- Follow camera
- Ten race gates
- Speed and elapsed-time HUD
- Touch-and-hold steering, acceleration and brake buttons
- Keyboard support for desktop testing

## Run

Open this folder with Godot 4.3 or later and run the scene at res://scenes/main.tscn.

The renderer is set to Compatibility for broader mobile-device support. The project is configured for landscape mobile play and an expanding viewport so different screen ratios have room to display the HUD.

## Android test build

1. Install Godot 4.3 (or the same major/minor version used by this project).
2. In Godot, install the matching export templates from **Editor > Manage Export Templates**.
3. Configure the Android SDK and Java SDK paths in **Editor > Editor Settings > Export > Android**.
4. Open **Project > Export**, add an **Android** preset, and set a unique package name before exporting a debug APK.
5. Install the debug APK on an Android device and test touch controls, screen layout, performance and pause/restart.

No APK is included yet. The GitHub validation workflow checks project import and script parsing; it does not run the game or produce an Android package.

This remains a prototype and still needs device testing, collision/physics refinement, sound, final assets and release signing before publication.

## Android app metadata

- Display name: SM GAMES 3D WORLD
- Prototype version: 0.1.0
- Orientation: landscape
- Renderer: Godot Compatibility (mobile)

An Android export preset and export-template setup are still required before an APK can be generated. Do not use the legacy Android workflows in the repository for this Godot project; they build the separate original app.
