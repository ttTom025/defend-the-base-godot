# Defend The Base - Godot Version

AFK-style reverse 1945 defense game.

## Features
- Stationary defense systems chosen/placed before the game (AA Turret, SAM, Laser, Machine Gun, Heavy Cannon)
- Flying planes called during the game (auto-shoot the boss)
- Scrolling background
- Boss plane attacks the home
- Home HP and Boss HP
- Atomic Boom special

## How to Run
1. Install Godot 4.8 or later
2. Open this folder as a project in Godot
3. Press F5 or click Play

## Controls
- Call Plane button: send flying allies (charges regenerate)
- Atomic Boom button: big damage

Stationary defenses are pre-placed (edit `_setup_default_defenses` or extend with a selection UI).
Planes and turrets both auto-attack the enemy boss plane.
