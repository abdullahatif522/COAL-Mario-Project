# COAL Mario Project (16-bit x86 DOS Assembly)

A 2-member group project implementing a 3-level 16-bit x86 DOS `.COM` Super Mario-style platformer in NASM (`VGA Mode 13h`, custom `INT 09h` keyboard handler, and 8253 PIT PC speaker audio).

## Member 1 (`abdullahatif522`): Core System, Input, Physics & Gameplay Logic (`member1_gameplay.asm`)
- **Initialization & Main Loop:** `start`, `reset_full_game`, `main_loop`, `exit_game`
- **Keyboard Interrupt Handler (`INT 09h`):** `install_keyboard`, `restore_keyboard`, `keyboard_isr`
- **Level Loader:** `load_level`
- **Mario Physics & Tile Collision:** `update_mario`
- **Tile Lookup Helpers:** `get_tile_at_pixel`, `is_solid_pixel`
- **Collectibles & Goal Flag:** `check_items_and_goal`
- **Enemy AI & Combat:** `update_enemies`
- **Life & Game Over Handling:** `lose_life`
- **Runtime State & Buffers:** Game state variables, `active_map`, and `enemies`

## Member 2 (`Anfaljameel01`): Graphics Engine, HUD/Text, Sound & Assets (`member2_rendering_audio_data.asm`)
- **World, Scenery & Tile Renderer:** `draw_world`, `draw_scenery`, `draw_tile`
- **Primitives & Double Buffering:** `fill_rect`, `draw_sprite_12x12`, `flip_buffer`, `wait_vsync`
- **HUD & End Screens:** `draw_hud`, `draw_end_screen`
- **ROM BIOS 8x8 Font Renderer:** `draw_char_buf`, `draw_string_buf`, `draw_number_buf`, `draw_number_2d_buf`, `draw_number_1d_buf`
- **PC Speaker Sound Effects (8253 PIT):** `play_tone`, `speaker_off`, `sfx_jump`, `sfx_coin`, `sfx_stomp`, `sfx_hurt`, `sfx_level_win`
- **Assets & Level Data:** `str_*`, `sprite_mario`, `sprite_goomba`, `sprite_coin`, `level1_map`–`level3_map`, `level1_enemies`–`level3_enemies`
