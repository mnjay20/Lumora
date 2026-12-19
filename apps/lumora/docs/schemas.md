# Lumora Storage & Universe Schemas

This document defines all local configuration, authentication, player save, cache, and per-universe manifest schemas for Lumora.

---

## Overview

| File | Format | Location | Purpose |
| :--- | :--- | :--- | :--- |
| `settings.cfg` | `ConfigFile` (INI) | `user://settings.cfg` | Device-local audio, display, and gameplay preferences. |
| `auth.dat` | Encrypted JSON | `user://auth.dat` | Active session `user_id` and long-lived `refresh_token`. |
| `save_data.json` | JSON | `user://save_data.json` | Mutable player progress scoped per `universe_id`. |
| `index.json` | JSON | `user://universes/index.json` | Local cache registry of downloaded universe `.pck` bundles. |
| `manifest.json` | JSON | `res://universes/<universe_id>/manifest.json` | Read-only universe metadata packed inside each `.pck`. |

---

## 1. `user://settings.cfg` (`ConfigFile` — Local Device Settings)

Use Godot's `ConfigFile` for device-specific settings that persist independently of player saves or logouts (so resetting a save does not reset volume, display, or subtitle settings).

```ini
[meta]
schema_version=1

[audio]
master_volume=1.0
bgm_volume=0.8
sfx_volume=1.0
voice_volume=1.0
muted=false

[display]
fullscreen=false
vsync=true

[gameplay]
subtitles_enabled=true
language="en"
show_virtual_joystick=true
```

> **Optional desktop extension:** If you add desktop key rebinding later, store overrides under an `[input]` section in `user://settings.cfg`.

---

## 2. `user://auth.dat` (Encrypted JSON — Session & Refresh Token)

Keep the **short-lived `access_token` in RAM only** (never write it to disk). Store the **long-lived `refresh_token`** and **`user_id`** in a dedicated encrypted file, separate from `save_data.json` and `settings.cfg`.

```json
{
  "schema_version": 1,
  "user_id": "usr_12345",
  "refresh_token": "eyJhbGciOi...",
  "expires_at": 1798248000.0
}
```

### Auth & Security Rules
- **Encryption:** Write using `FileAccess.open_encrypted_with_pass()` with a device-bound key (e.g., `(OS.get_unique_id() + "_lumora_auth").sha256_text()`). On Android, `user://` lives inside the app's private internal sandbox; for stricter production security later, you can swap this storage layer for Android Keystore / `EncryptedSharedPreferences`.
- **Backend Verification:** Pair client-side storage with **refresh token rotation** and **server-side revocation** on your FastAPI backend. Always derive `user_id` on the backend from the verified `access_token` (e.g., JWT `sub` claim) — never trust a client-sent `user_id` for authorization.
- **On Launch:** Read `refresh_token` from `user://auth.dat` and request a fresh `access_token` into RAM.
- **On Logout:** Revoke the refresh token on the backend, clear `_access_token = ""` in RAM, and delete `user://auth.dat`.

---

## 3. `user://save_data.json` (`JSON` — Player Progress)

Mutable player progress scoped by `universe_id` so mounted universes never collide with overworld or each other's IDs. Static definitions (coordinates, titles, prompts) stay in each universe's `manifest.json` so updating a `.pck` never breaks existing saves.

```json
{
  "schema_version": 2,
  "user_id": "usr_12345",
  "updated_at": 1797643383.0,
  "pending_sync": false,
  "player": {
    "current_universe": "overworld",
    "current_scene": "overworld",
    "spawn_tag": "campfire_main",
    "position": { "x": 819.1, "y": 47.8 }
  },
  "unlocked_universes": [
    "overworld",
    "misty_dimension"
  ],
  "universes": {
    "overworld": {
      "visited_reflection_sites": ["overworld_campfire_1"],
      "completed_puzzles": [],
      "completed_minigames": [],
      "flags": {
        "met_lumi": true
      }
    },
    "misty_dimension": {
      "visited_reflection_sites": ["misty_campfire_1"],
      "completed_puzzles": ["misty_lantern_puzzle"],
      "completed_minigames": [],
      "flags": {
        "rested_at_cliffside": true,
        "lanterns_lit": true
      }
    }
  }
}
```

### Save Data Rules
- **`schema_version` (`int`):** Checked on load in `apply_state()` to migrate older saves if fields are added or renamed.
- **`user_id` (`String`):** Stores the owning user ID (or `"guest"` offline) to prevent Player B from loading or overwriting Player A's local save on a shared device (alternatively scope files as `user://save_<user_id>.json`). If a guest later logs in, claim the local save by updating `user_id` and syncing up.
- **`updated_at` (`float`):** Unix timestamp (`Time.get_unix_time_from_system()`) for resolving local vs. cloud save conflicts.
- **`pending_sync` (`bool`):** Marks unsynced local changes so failed cloud uploads can be retried on next launch/reconnect.
- **Atomic Writes:** Write to `user://save_data.json.tmp` first, then rename to `user://save_data.json` via `DirAccess.rename_absolute()` so a crash mid-write cannot corrupt the save.

---

## 4. `user://universes/index.json` (`JSON` — Downloaded `.pck` Cache)

Tracks downloaded universe `.pck` bundles cached locally so the client knows which version is on disk and whether an update is required.

```json
{
  "schema_version": 1,
  "universes": {
    "misty_dimension": {
      "version": "1.0.2",
      "pck_path": "user://universes/misty_dimension.pck",
      "entry_scene": "res://universes/misty_dimension/scenes/main.tscn",
      "sha256": "a1b2c3d4...",
      "size_bytes": 12451840,
      "downloaded_at": 1797643383.0
    }
  }
}
```

### Mounting Rules
1. **Namespace `.pck` paths:** Pack each universe under `res://universes/<universe_id>/...` so `ProjectSettings.load_resource_pack(pck_path)` never overwrites core `res://scenes/` or `res://managers/`.
2. **Register on mount:** After loading the `.pck`, call `SceneManager.register_scene(StringName(universe_id), entry_scene)` and `SceneManager.change_scene(universe_id)`.

---

## 5. `res://universes/<universe_id>/manifest.json` (Inside Each `.pck`)

Read-only metadata bundled inside each universe `.pck`. Defines spawn points, reflection sites, puzzle portals, minigame portals, universe travel teleporters, and default flags. Lumi can also read this file to know what content exists in the active universe, where it is located, and what hints to offer.

```json
{
  "schema_version": 1,
  "universe_id": "misty_dimension",
  "display_name": "Misty Dimension",
  "version": "1.0.2",
  "description": "A floating archipelago of fog-covered puzzle islands.",
  "entry_scene": "res://universes/misty_dimension/scenes/main.tscn",
  "bgm": "res://universes/misty_dimension/audio/ambient_mist.ogg",

  "spawn_points": {
    "entrance": {
      "scene": "res://universes/misty_dimension/scenes/main.tscn",
      "position": { "x": 120.0, "y": 480.0 }
    },
    "uni_tele_spawn": {
      "scene": "res://universes/misty_dimension/scenes/main.tscn",
      "position": { "x": 130.0, "y": 480.0 }
    }
  },

  "reflection_sites": [
    {
      "id": "misty_campfire_1",
      "title": "Cliffside Campfire",
      "position": { "x": 819.1, "y": 47.9 },
      "prompt_text": "Rest at Campfire",
      "reflection_topic": "What helped you stay calm today?",
      "required_flags": [],
      "sets_flags": {
        "rested_at_cliffside": true
      },
      "lumi_hint": "You can pause here anytime to catch your breath."
    }
  ],

  "puzzle_portals": [
    {
      "id": "misty_lantern_puzzle",
      "title": "Lantern Alignment",
      "position": { "x": 640.0, "y": 380.0 },
      "prompt_text": "Enter Puzzle",
      "target_scene": "res://universes/misty_dimension/scenes/lantern_puzzle.tscn",
      "spawn_tag": "puzzle_start",
      "required_flags": [],
      "sets_flags": {
        "lanterns_lit": true
      },
      "lumi_hint": "Try matching the glowing symbols on the stone pillars."
    }
  ],

  "minigame_portals": [
    {
      "id": "misty_wind_glide",
      "title": "Cloud Glider",
      "position": { "x": 1420.0, "y": -210.0 },
      "prompt_text": "Enter Mini-Game",
      "target_scene": "res://universes/misty_dimension/scenes/wind_glide.tscn",
      "spawn_tag": "glide_start",
      "required_flags": ["lanterns_lit"],
      "sets_flags": {
        "wind_trial_cleared": true
      },
      "lumi_hint": "Ride the updrafts between the floating rocks."
    }
  ],

  "universe_travel_teleports": [
    {
      "id": "misty_uni_tele",
      "title": "Universe Travel Gate",
      "position": { "x": 90.0, "y": 480.0 },
      "prompt_text": "Travel Between Universes",
      "return_spawn_tag": "uni_tele_spawn",
      "required_flags": [],
      "allowed_universes": []
    }
  ],

  "default_flags": {
    "rested_at_cliffside": false,
    "lanterns_lit": false,
    "wind_trial_cleared": false
  }
}
```

### `universe_travel_teleports` Runtime Behavior
- **`allowed_universes: []` (empty):** Displays all universes the player has visited/unlocked in `save_data.json` (`unlocked_universes` or `universes` keys).
- **`return_spawn_tag`:** Used by `SceneManager` to place the player beside this teleporter when traveling back to this universe.
