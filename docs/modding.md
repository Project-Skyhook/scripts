# Script support for mods

## Callbacks

Enabled mods can implement these functions. `<id>` is the normalized mod ID. Export each one with `global function` in the matching script context.

| VM | Early callback | Late callback |
|---|---|---|
| SERVER | `CodeCallback_<id>_ModPreInit` | `CodeCallback_<id>_ModInit` |
| CLIENT | `ClientCodeCallback_<id>_ModPreInit` | `ClientCodeCallback_<id>_ModInit` |
| UI | `UICodeCallback_<id>_ModPreInit` | `UICodeCallback_<id>_ModInit` |

`ModPreInit` runs before networking and the shared systems start, so register things there. `ModInit` runs at the end of level init (not in the lobby on SERVER and CLIENT), just before remote functions are locked. In UI it runs after the menus are created.

## Register in ModPreInit

- `RegisterDamageSourceId( weaponRef )` on SERVER and CLIENT. Needed for any new weapon or damage source. Registering later throws an error. Register the same sources in the same order in both VMs.
- `RegisterCustomLootDataTable( $"datatable/example.rpak" )` in all three VMs. The table uses the `survival_loot` columns. A reference that already exists throws an error.
- `RegisterScriptedAttachment( CustomHopupData )` in all three VMs.
- `RegisterCustomMap( name, displayName, image, squareImage )`, see below.
- `CharacterSelect_RegisterMenuOverride( resource )` in UI, used when the playlist sets `character_select_menu_override 1`.

Mod characters are declared in `mod.vdf`; the scripts register them automatically.

## Maps

Put the map's VPKs in `mods/<mod>/vpk/`, its RPaks in `paks/Win64/`, and its level scripts under `scripts/levels/`. Add it to a playlist in the mod's `playlists_r5_patch.txt`. The lobby lists every map that is both in the playlist and installed.

```squirrel
RegisterCustomMap( "mp_example", "Example Map", $"rui/menu/maps/mp_example" )
```

The name and artwork are optional. An image called `rui/menu/maps/<map>` in a frontend pack is found without registering it. The map must supply the spawn points and markers its gamemode needs.

## Playlist variables

| Variable | Effect |
|---|---|
| `character_passives_enabled` | Gives legend passives outside survival |
| `character_select_compact_grid` | Groups legends by class. Needs a menu override with `ClassShelf0` to `ClassShelf4` |
| `loot_show_installed_attachments` | Shows a ground weapon's own attachments in the pickup prompt |
| `weapon_pickup_hint_rui` | Replaces the weapon pickup prompt |
