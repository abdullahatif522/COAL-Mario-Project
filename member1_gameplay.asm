; ============================================================================
; COAL Mario Project - Member 1: Core System, Input, Physics & Gameplay Logic
; Extracted from mario.asm (Lines 1-708, 1533-1564, 1722-1727)
;
; External dependencies provided by Member 2 (Rendering, Audio & Level Data):
;   Procedures: draw_world, draw_hud, draw_end_screen, flip_buffer,
;               wait_vsync, speaker_off, sfx_jump, sfx_coin, sfx_stomp,
;               sfx_hurt, sfx_level_win
;   Data:       level1_map, level1_enemies, level2_map, level2_enemies,
;               level3_map, level3_enemies
; ============================================================================

bits 16
org 100h
section .text
start:
    ; Ensure DS = CS
    push cs
    pop ds

    ; Calculate back-buffer segment (CS + 1000h = next 64KB boundary)
    mov ax, cs
    add ax, 1000h
    mov [buf_seg], ax

    ; Switch to VGA Mode 13h (320x200, 256 colors)
    mov ax, 0013h
    int 10h

    ; Install custom keyboard interrupt handler (INT 09h) for smooth multi-key controls
    call install_keyboard

reset_full_game:
    mov word [score], 0
    mov byte [coins_collected], 0
    mov byte [lives], 3
    mov byte [current_level], 1
    mov byte [game_state], 0        ; 0 = Playing, 1 = Game Over, 2 = Victory

    call load_level

; ============================================================================
; MAIN GAME LOOP (60 FPS synced to VGA Vertical Retrace)
; ============================================================================
main_loop:
    ; Check ESC key to quit at any time
    cmp byte [key_esc], 1
    je exit_game

    ; Check current game state
    cmp byte [game_state], 0
    jne .end_screen_state

    ; --- ACTIVE GAMEPLAY STATE ---
    call update_mario
    call update_enemies
    call check_items_and_goal
    call draw_world
    call draw_hud
    call flip_buffer
    call wait_vsync
    inc byte [anim_tick]
    jmp main_loop

.end_screen_state:
    ; --- GAME OVER OR VICTORY SCREEN ---
    call draw_end_screen
    call wait_vsync

    ; Press R or SPACE to restart the game
    cmp byte [key_r], 1
    je reset_full_game
    cmp byte [key_space], 1
    je reset_full_game
    jmp main_loop

exit_game:
    call speaker_off
    call restore_keyboard

    ; Return to DOS 80x25 Text Mode (03h)
    mov ax, 0003h
    int 10h

    ; Exit to DOS
    mov ax, 4C00h
    int 21h

; ============================================================================
; KEYBOARD INTERRUPT HANDLER (INT 09h)
; Tracks simultaneous Left, Right, Jump, Restart, and Esc key presses/releases
; ============================================================================
install_keyboard:
    cli
    push es
    xor ax, ax
    mov es, ax
    mov ax, [es:09h*4]
    mov [old_int09_off], ax
    mov ax, [es:09h*4+2]
    mov [old_int09_seg], ax

    mov word [es:09h*4], keyboard_isr
    mov [es:09h*4+2], cs
    pop es
    sti
    ret

restore_keyboard:
    cli
    push es
    xor ax, ax
    mov es, ax
    mov ax, [old_int09_off]
    mov [es:09h*4], ax
    mov ax, [old_int09_seg]
    mov [es:09h*4+2], ax
    pop es
    sti
    ret

keyboard_isr:
    push ax
    push bx
    push ds

    push cs
    pop ds

    in al, 60h              ; Read scan code from keyboard controller port 60h

    ; Ignore extended 0xE0 prefix byte
    cmp al, 0E0h
    je .isr_done

    mov bl, al
    and bl, 7Fh             ; BL = base key scancode (bits 0..6)
    rol al, 1               ; Bit 7 (release flag) moves into Bit 0
    and al, 1
    xor al, 1               ; AL = 1 if key pressed, 0 if key released

    ; Left Arrow (4Bh) or 'A' (1Eh)
    cmp bl, 4Bh
    je .set_left
    cmp bl, 1Eh
    je .set_left

    ; Right Arrow (4Dh) or 'D' (20h)
    cmp bl, 4Dh
    je .set_right
    cmp bl, 20h
    je .set_right

    ; Up Arrow (48h), 'W' (11h), or Spacebar (39h)
    cmp bl, 48h
    je .set_jump
    cmp bl, 11h
    je .set_jump
    cmp bl, 39h
    je .set_space

    ; 'R' key (13h) for restart
    cmp bl, 13h
    je .set_r

    ; ESC key (01h)
    cmp bl, 01h
    je .set_esc
    jmp .isr_done

.set_left:
    mov [key_left], al
    jmp .isr_done
.set_right:
    mov [key_right], al
    jmp .isr_done
.set_space:
    mov [key_space], al
    jmp .isr_done
.set_jump:
    mov [key_jump], al
    jmp .isr_done
.set_r:
    mov [key_r], al
    jmp .isr_done
.set_esc:
    mov [key_esc], al

.isr_done:
    ; Send End-Of-Interrupt (EOI) to Master PIC
    mov al, 20h
    out 20h, al

    pop ds
    pop bx
    pop ax
    iret

; ============================================================================
; LEVEL LOADER
; Copies the current level's tilemap and enemy spawn table into active memory
; ============================================================================
load_level:
    push es
    push ds
    pop es

    ; Reset Mario's starting position and velocity
    mov word [mario_x], 24
    mov word [mario_y], 132
    mov word [mario_vx], 0
    mov word [mario_vy], 0
    mov byte [mario_on_ground], 0
    mov byte [mario_dir], 0
    mov byte [gravity_tick], 0

    ; Select level data pointers based on current_level (1, 2, or 3)
    cmp byte [current_level], 1
    je .lvl1
    cmp byte [current_level], 2
    je .lvl2
    jmp .lvl3

.lvl1:
    mov si, level1_map
    mov bx, level1_enemies
    jmp .copy_data
.lvl2:
    mov si, level2_map
    mov bx, level2_enemies
    jmp .copy_data
.lvl3:
    mov si, level3_map
    mov bx, level3_enemies

.copy_data:
    ; Copy 320 bytes (20 columns x 16 rows) into active_map
    mov di, active_map
    mov cx, 320
    rep movsb

    ; Copy 4 enemies (each 4 words = 8 bytes -> 32 bytes total)
    mov si, bx
    mov di, enemies
    mov cx, 16
    rep movsw

    pop es
    ret

; ============================================================================
; TILE LOOKUP HELPERS
; Map Grid: 20 columns (16px wide each = 320px) x 16 rows (12px tall each = 192px)
; ============================================================================
; Input:  AX = pixel X, BX = pixel Y
; Output: AL = tile ID, SI = address in active_map
get_tile_at_pixel:
    push bx
    push cx
    push dx

    ; Clamp X to 0..319, Y to 0..191
    cmp ax, 0
    jge .x_ok
    xor ax, ax
.x_ok:
    cmp ax, 319
    jle .y_check
    mov ax, 319
.y_check:
    cmp bx, 0
    jge .y_ok
    xor bx, bx
.y_ok:
    cmp bx, 191
    jle .compute
    mov bx, 191

.compute:
    ; Column = X / 16
    shr ax, 4
    mov cx, ax              ; CX = column (0..19)

    ; Row = Y / 12
    mov ax, bx
    xor dx, dx
    mov bx, 12
    div bx                  ; AX = row (0..15)

    ; Map index = Row * 20 + Column
    imul ax, 20
    add ax, cx
    mov si, active_map
    add si, ax
    mov al, [si]

    pop dx
    pop cx
    pop bx
    ret

; Input:  AX = pixel X, BX = pixel Y
; Output: AL = 1 if solid block, 0 if passable
is_solid_pixel:
    push si
    call get_tile_at_pixel
    pop si
    ; Solid tiles: 1 (Ground), 2 (Brick), 3 ('?' Block), 4 (Pipe), 7 (Empty Block)
    cmp al, 1
    je .solid
    cmp al, 2
    je .solid
    cmp al, 3
    je .solid
    cmp al, 4
    je .solid
    cmp al, 7
    je .solid
    xor al, al
    ret
.solid:
    mov al, 1
    ret

section .data

; --- Game State Variables ---
buf_seg         dw 0
old_int09_off   dw 0
old_int09_seg   dw 0

key_left        db 0
key_right       db 0
key_jump        db 0
key_space       db 0
key_r           db 0
key_esc         db 0


score           dw 0
coins_collected db 0
lives           db 3
current_level   db 1
game_state      db 0                ; 0 = Play, 1 = Game Over, 2 = Victory

tile_row        dw 0
tile_col        dw 0

; --- Runtime Active Map & Enemy Buffers ---
active_map:
    times 320 db 0

