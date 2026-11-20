# COAL Mario Project (16-bit x86 DOS Assembly)

## Member 1: Core System, Input, Physics & Gameplay Logic (`member1_gameplay.asm`)

This module contains the core engine and gameplay logic extracted from `mario.asm`:

- **Initialization & Main Loop:** `start`, `reset_full_game`, `main_loop`, `exit_game`
- **Keyboard Interrupt Handler (`INT 09h`):** `install_keyboard`, `restore_keyboard`, `keyboard_isr`
- **Level Loader:** `load_level`
- **Mario Physics & Tile Collision:** `update_mario`
- **Tile Lookup Helpers:** `get_tile_at_pixel`, `is_solid_pixel`
- **Collectibles & Goal Flag:** `check_items_and_goal`
- **Enemy AI & Combat:** `update_enemies`
- **Life & Game Over Handling:** `lose_life`
- **Runtime State & Buffers:** Game state variables, `active_map`, and `enemies`

### Integration with Member 2
Member 2 provides the graphics rendering engine (`draw_world`, `draw_hud`, `draw_end_screen`, `flip_buffer`, `wait_vsync`), PC speaker sound effects (`speaker_off`, `sfx_*`), sprites, and level data (`level1_map`–`level3_map`, `level1_enemies`–`level3_enemies`).
