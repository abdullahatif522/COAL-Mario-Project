; ============================================================================
; COAL Mario Project - Member 2: Graphics Engine, HUD/Text, Sound & Assets
; Extracted from mario.asm (Lines 710-1528, 1566-1720)
;
; Shared state & buffers provided by Member 1 (member1_gameplay.asm):
;   Variables: buf_seg, mario_x, mario_y, mario_dir, anim_tick, flip_flag,
;              score, coins_collected, lives, current_level, game_state,
;              tile_row, tile_col
;   Buffers:   active_map, enemies
; ============================================================================

; ============================================================================
; GRAPHICS RENDERING ENGINE (Double-Buffered VGA Mode 13h)
; ============================================================================
draw_world:
    ; 1. Fill sky background in back-buffer
    push es
    mov es, [buf_seg]
    xor di, di

    ; Top 16 pixels: dark navy HUD bar (color 1)
    mov cx, 320 * 16 / 2
    mov ax, 0101h
    rep stosw

    ; Remaining 184 lines: classic Mario sky blue depending on level
    mov al, 35h                     ; Bright sky blue (Level 1 & 3)
    cmp byte [current_level], 2
    jne .fill_sky
    mov al, 11h                     ; Underground/Night dark blue (Level 2)
.fill_sky:
    mov ah, al
    mov cx, 320 * 184 / 2
    rep stosw
    pop es

    ; 2. Draw decorative clouds & bushes
    call draw_scenery

    ; 3. Draw 20x16 Tilemap Grid
    mov si, active_map
    mov word [tile_row], 0

.row_loop:
    mov word [tile_col], 0

.col_loop:
    mov al, [si]
    cmp al, 0
    je .next_tile

    ; Compute screen X = tile_col * 16, screen Y = tile_row * 12
    mov bx, [tile_col]
    shl bx, 4                       ; BX = X
    mov dx, [tile_row]
    imul dx, 12                     ; DX = Y

    push si
    call draw_tile
    pop si

.next_tile:
    inc si
    inc word [tile_col]
    cmp word [tile_col], 20
    jl .col_loop

    inc word [tile_row]
    cmp word [tile_row], 16
    jl .row_loop

    ; 4. Draw Active Goomba Enemies
    mov si, enemies
    mov cx, 4
.draw_enemies_loop:
    push cx
    cmp word [si+6], 1
    jne .skip_enemy
    mov bx, [si]
    mov dx, [si+2]
    push si
    mov si, sprite_goomba
    mov byte [flip_flag], 0
    ; Toggle horizontal flip every 8 frames for walking waddle animation
    mov al, [anim_tick]
    shr al, 3
    and al, 1
    mov [flip_flag], al
    call draw_sprite_12x12
    pop si
.skip_enemy:
    add si, 8
    pop cx
    loop .draw_enemies_loop

    ; 5. Draw Mario Sprite
    mov bx, [mario_x]
    mov dx, [mario_y]
    mov al, [mario_dir]
    mov [flip_flag], al
    mov si, sprite_mario
    call draw_sprite_12x12

    ret

; ============================================================================
; DECORATIVE SCENERY (Clouds & Hills in Sky)
; ============================================================================
draw_scenery:
    ; Draw 3 fluffy white clouds across the sky
    mov bx, 36
    mov dx, 32
    mov cx, 24
    mov bp, 10
    mov al, 0Fh
    call fill_rect

    mov bx, 145
    mov dx, 26
    mov cx, 28
    mov bp, 10
    mov al, 0Fh
    call fill_rect

    mov bx, 250
    mov dx, 36
    mov cx, 24
    mov bp, 10
    mov al, 0Fh
    call fill_rect
    ret

; ============================================================================
; TILE RENDERER (16x12 pixels per tile)
; Input: AL = Tile ID, BX = Pixel X, DX = Pixel Y
; ============================================================================
draw_tile:
    cmp al, 1
    jne .check_brick
    jmp .ground_tile
.check_brick:
    cmp al, 2
    jne .check_question
    jmp .brick_tile
.check_question:
    cmp al, 3
    jne .check_pipe
    jmp .question_tile
.check_pipe:
    cmp al, 4
    jne .check_coin
    jmp .pipe_tile
.check_coin:
    cmp al, 5
    jne .check_flag
    jmp .coin_tile
.check_flag:
    cmp al, 6
    jne .check_empty
    jmp .flag_tile
.check_empty:
    cmp al, 7
    jne .tile_done
    jmp .empty_tile
.tile_done:
    ret

.ground_tile:
    ; Classic reddish-brown ground block with bright top highlight & mortar lines
    mov cx, 16
    mov bp, 12
    mov al, 06h                     ; Brown fill
    call fill_rect
    mov cx, 16
    mov bp, 2
    mov al, 2Ah                     ; Orange-tan top edge
    call fill_rect
    add bx, 7
    mov cx, 2
    mov bp, 12
    mov al, 00h                     ; Vertical mortar line
    call fill_rect
    ret

.brick_tile:
    ; Classic brick wall pattern
    mov cx, 16
    mov bp, 12
    mov al, 04h                     ; Brick red
    call fill_rect
    ; Horizontal mortar lines
    mov cx, 16
    mov bp, 1
    mov al, 06h
    call fill_rect
    push dx
    add dx, 6
    mov cx, 16
    mov bp, 1
    mov al, 00h
    call fill_rect
    pop dx
    ; Vertical mortar joints
    push bx
    add bx, 7
    mov cx, 1
    mov bp, 6
    mov al, 00h
    call fill_rect
    pop bx
    push bx
    push dx
    add bx, 3
    add dx, 6
    mov cx, 1
    mov bp, 6
    mov al, 00h
    call fill_rect
    pop dx
    pop bx
    ret

.question_tile:
    ; Golden '?' prize block
    mov cx, 16
    mov bp, 12
    mov al, 0Eh                     ; Bright gold/yellow
    call fill_rect
    ; Border highlight
    mov cx, 16
    mov bp, 1
    mov al, 06h
    call fill_rect
    ; Draw '?' symbol in center
    push bx
    push dx
    add bx, 6
    add dx, 2
    mov cx, 4
    mov bp, 2
    mov al, 06h
    call fill_rect
    add bx, 2
    add dx, 2
    mov cx, 2
    mov bp, 3
    mov al, 06h
    call fill_rect
    sub bx, 1
    add dx, 4
    mov cx, 2
    mov bp, 2
    mov al, 06h
    call fill_rect
    pop dx
    pop bx
    ret

.empty_tile:
    ; Used / hit block (steel gray-brown)
    mov cx, 16
    mov bp, 12
    mov al, 08h
    call fill_rect
    ret

.pipe_tile:
    ; Classic green warp pipe with light green specular highlight
    mov cx, 16
    mov bp, 12
    mov al, 02h                     ; Dark green
    call fill_rect
    push bx
    add bx, 3
    mov cx, 4
    mov bp, 12
    mov al, 0Ah                     ; Bright lime highlight stripe
    call fill_rect
    pop bx
    ret

.coin_tile:
    ; Spinning golden coin sprite centered in tile
    add bx, 2
    mov byte [flip_flag], 0
    mov si, sprite_coin
    call draw_sprite_12x12
    ret

.flag_tile:
    ; Goal Flagpole + Green triangular banner
    push bx
    push dx
    add bx, 7
    mov cx, 2
    mov bp, 12
    mov al, 0Fh                     ; White pole
    call fill_rect
    sub bx, 6
    add dx, 1
    mov cx, 6
    mov bp, 5
    mov al, 0Ah                     ; Bright green flag banner
    call fill_rect
    pop dx
    pop bx
    ret

; ============================================================================
; FILLED RECTANGLE PRIMITIVE (Draws to offscreen back-buffer)
; Input: BX = X, DX = Y, CX = Width, BP = Height, AL = Color
; ============================================================================
fill_rect:
    push es
    push di
    push ax
    push bx
    push cx
    push dx
    push bp

    mov es, [buf_seg]

    ; Compute initial offset DI = Y * 320 + X
    push ax
    mov ax, dx
    imul ax, 320
    add ax, bx
    mov di, ax
    pop ax

.row_lp:
    push cx
    push di
    rep stosb
    pop di
    pop cx
    add di, 320
    dec bp
    jnz .row_lp

    pop bp
    pop dx
    pop cx
    pop bx
    pop ax
    pop di
    pop es
    ret

; ============================================================================
; 12x12 PIXEL-ART SPRITE RENDERER (With Transparency & Horizontal Flip)
; Input: SI = Sprite data pointer (144 bytes), BX = X, DX = Y, [flip_flag]
; Color 00h is treated as transparent
; ============================================================================
draw_sprite_12x12:
    push es
    push di
    push ax
    push bx
    push cx
    push dx

    mov es, [buf_seg]

    ; Compute top-left pixel offset DI = Y * 320 + X
    mov ax, dx
    imul ax, 320
    add ax, bx
    mov di, ax

    mov cx, 12                      ; 12 rows

.row_loop:
    push cx
    push di

    cmp byte [flip_flag], 1
    je .flipped_row

    ; --- Normal Left-to-Right Row ---
    mov cx, 12
.col_norm:
    lodsb
    cmp al, 0
    je .skip_norm
    mov [es:di], al
.skip_norm:
    inc di
    loop .col_norm
    jmp .next_row

    ; --- Horizontally Mirrored Row ---
.flipped_row:
    add di, 11
    mov cx, 12
.col_flip:
    lodsb
    cmp al, 0
    je .skip_flip
    mov [es:di], al
.skip_flip:
    dec di
    loop .col_flip

.next_row:
    pop di
    add di, 320
    pop cx
    loop .row_loop

    pop dx
    pop cx
    pop bx
    pop ax
    pop di
    pop es
    ret

; ============================================================================
; DOUBLE BUFFER FLIP & VSYNC
; ============================================================================
flip_buffer:
    push ds
    push es
    push si
    push di
    push cx

    mov ds, [buf_seg]
    mov ax, 0A000h
    mov es, ax
    xor si, si
    xor di, di
    mov cx, 32000                   ; 64,000 bytes = 32,000 words
    rep movsw

    pop cx
    pop di
    pop si
    pop es
    pop ds
    ret

wait_vsync:
    mov dx, 03DAh
.wait_end:
    in al, dx
    test al, 08h
    jnz .wait_end
.wait_start:
    in al, dx
    test al, 08h
    jz .wait_start
    ret

; ============================================================================
; HUD RENDERER (Draws Score, Coins, Lives, and Level using BIOS Font / Direct)
; Draws directly onto the top bar of the back-buffer using BIOS 8x8 ROM font
; ============================================================================
draw_hud:
    ; "MARIO:" at col 1
    mov si, str_mario
    mov bx, 8
    mov dx, 4
    mov ah, 0Fh                     ; White
    call draw_string_buf

    ; 5-digit Score
    mov ax, [score]
    mov bx, 56
    mov dx, 4
    mov ah, 0Eh                     ; Yellow
    call draw_number_buf

    ; "COINS:" at col 112
    mov si, str_coins
    mov bx, 108
    mov dx, 4
    mov ah, 0Fh
    call draw_string_buf

    xor ah, ah
    mov al, [coins_collected]
    mov bx, 156
    mov dx, 4
    mov ah, 0Eh
    call draw_number_2d_buf

    ; "LIVES:" at col 184
    mov si, str_lives
    mov bx, 184
    mov dx, 4
    mov ah, 0Fh
    call draw_string_buf

    xor ah, ah
    mov al, [lives]
    mov bx, 232
    mov dx, 4
    mov ah, 0Ch                     ; Bright Red
    call draw_number_1d_buf

    ; "WORLD 1-" at col 248
    mov si, str_level
    mov bx, 252
    mov dx, 4
    mov ah, 0Fh
    call draw_string_buf

    xor ah, ah
    mov al, [current_level]
    mov bx, 300
    mov dx, 4
    mov ah, 0Ah                     ; Bright Green
    call draw_number_1d_buf
    ret

; ============================================================================
; GAME OVER & VICTORY SCREEN RENDERER
; ============================================================================
draw_end_screen:
    call draw_world
    call draw_hud

    ; Draw centered dark dialog box (X=60, Y=60, W=200, H=80)
    mov bx, 60
    mov dx, 60
    mov cx, 200
    mov bp, 80
    mov al, 00h
    call fill_rect

    ; Gold border around dialog box
    mov bx, 60
    mov dx, 60
    mov cx, 200
    mov bp, 2
    mov al, 0Eh
    call fill_rect
    mov dx, 138
    call fill_rect

    cmp byte [game_state], 2
    je .victory_text

    ; --- GAME OVER TEXT ---
    mov si, str_gameover
    mov bx, 124
    mov dx, 78
    mov ah, 0Ch                     ; Red
    call draw_string_buf
    jmp .common_end_text

.victory_text:
    ; --- VICTORY TEXT ---
    mov si, str_victory
    mov bx, 88
    mov dx, 78
    mov ah, 0Ah                     ; Green
    call draw_string_buf

.common_end_text:
    mov si, str_final_score
    mov bx, 96
    mov dx, 98
    mov ah, 0Fh
    call draw_string_buf

    mov ax, [score]
    mov bx, 184
    mov dx, 98
    mov ah, 0Eh
    call draw_number_buf

    mov si, str_restart
    mov bx, 72
    mov dx, 118
    mov ah, 0Bh                     ; Cyan
    call draw_string_buf

    call flip_buffer
    ret

; ============================================================================
; ROM BIOS 8x8 FONT TEXT RENDERER (Draws directly to back-buffer!)
; ============================================================================
; Input: AL = ASCII char, AH = Color, BX = X, DX = Y
draw_char_buf:
    push es
    push ds
    push si
    push di
    push ax
    push bx
    push cx
    push dx

    mov cl, ah                      ; CL = color

    ; BIOS 8x8 font table resides at F000:FA6Eh for ASCII 0..127
    xor ah, ah
    shl ax, 3                       ; Multiply ASCII code by 8 bytes per glyph
    add ax, 0FA6Eh
    mov si, ax

    mov ax, 0F000h
    mov ds, ax
    mov es, [cs:buf_seg]

    ; Compute screen offset DI = Y * 320 + X
    mov ax, dx
    imul ax, 320
    add ax, bx
    mov di, ax

    mov ch, 8                       ; 8 scanlines per character
.char_row:
    lodsb                           ; AL = bitmask for this row
    mov ah, al
    mov dl, 8                       ; 8 pixels wide
.char_col:
    shl ah, 1
    jnc .skip_px
    mov [es:di], cl
.skip_px:
    inc di
    dec dl
    jnz .char_col

    add di, 320 - 8
    dec ch
    jnz .char_row

    pop dx
    pop cx
    pop bx
    pop ax
    pop di
    pop si
    pop ds
    pop es
    ret

; Input: SI = null-terminated string, BX = X, DX = Y, AH = Color
draw_string_buf:
    push ax
    push bx
    push si
.next_ch:
    lodsb
    cmp al, 0
    je .done_str
    call draw_char_buf
    add bx, 8
    jmp .next_ch
.done_str:
    pop si
    pop bx
    pop ax
    ret

; Draw 5-digit number in AX at (BX, DX) with color AH
draw_number_buf:
    push ax
    push bx
    push cx
    push dx
    push bp

    mov bp, dx                      ; BP = Y coordinate
    mov cl, ah                      ; CL = Color
    add bx, 32                      ; Rightmost digit X
    mov ch, 5                       ; 5 digits

.lp5:
    xor dx, dx
    push cx
    mov cx, 10
    div cx                          ; AX = AX / 10, DX = remainder
    pop cx
    push ax
    mov al, dl
    add al, '0'
    mov ah, cl
    mov dx, bp
    call draw_char_buf
    pop ax
    sub bx, 8
    dec ch
    jnz .lp5

    pop bp
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; Draw 2-digit number in AL at (BX, DX) with color AH
draw_number_2d_buf:
    push ax
    push bx
    push cx
    push dx

    mov cl, ah                      ; CL = color
    xor ah, ah
    mov ch, 10
    div ch                          ; AL = tens, AH = ones
    push ax
    add al, '0'
    mov ah, cl
    call draw_char_buf
    pop ax
    add bx, 8
    mov al, ah
    add al, '0'
    mov ah, cl
    call draw_char_buf

    pop dx
    pop cx
    pop bx
    pop ax
    ret

; Draw 1-digit number in AL at (BX, DX) with color AH
draw_number_1d_buf:
    push ax
    add al, '0'
    call draw_char_buf
    pop ax
    ret

; ============================================================================
; RETRO PC SPEAKER SOUND EFFECTS (Authentic 8253 PIT Channel 2 Beeps)
; ============================================================================
; Input: AX = Frequency Divider, CX = Duration loop count
play_tone:
    push ax
    push cx
    push dx

    mov dx, ax
    mov al, 0B6h
    out 43h, al
    mov al, dl
    out 42h, al
    mov al, dh
    out 42h, al

    in al, 61h
    or al, 03h
    out 61h, al

.tone_wait:
    push cx
    mov cx, 450
.inner:
    nop
    loop .inner
    pop cx
    loop .tone_wait

    call speaker_off

    pop dx
    pop cx
    pop ax
    ret

speaker_off:
    push ax
    in al, 61h
    and al, 0FCh
    out 61h, al
    pop ax
    ret

sfx_jump:
    mov ax, 2600
    mov cx, 12
    call play_tone
    mov ax, 1800
    mov cx, 15
    call play_tone
    ret

sfx_coin:
    mov ax, 1200
    mov cx, 15
    call play_tone
    mov ax, 900
    mov cx, 25
    call play_tone
    ret

sfx_stomp:
    mov ax, 3200
    mov cx, 15
    call play_tone
    mov ax, 2000
    mov cx, 15
    call play_tone
    ret

sfx_hurt:
    mov ax, 3500
    mov cx, 25
    call play_tone
    mov ax, 4800
    mov cx, 35
    call play_tone
    ret

sfx_level_win:
    mov ax, 1800
    mov cx, 20
    call play_tone
    mov ax, 1500
    mov cx, 20
    call play_tone
    mov ax, 1200
    mov cx, 20
    call play_tone
    mov ax, 900
    mov cx, 40
    call play_tone
    ret

section .data
; --- UI Text Strings ---
str_mario       db 'MARIO:', 0
str_coins       db 'COINS:', 0
str_lives       db 'LIVES:', 0
str_level       db 'LVL 1-', 0
str_gameover    db 'GAME OVER!', 0
str_victory     db 'YOU WIN! SUPER MARIO!', 0
str_final_score db 'FINAL SCORE:', 0
str_restart     db 'PRESS R OR SPACE TO PLAY', 0

; ============================================================================
; PIXEL-ART SPRITES (12x12 pixels, standard VGA Mode 13h palette)
; Palette Key:
;   00h = Transparent
;   04h = Classic Red (Cap & Shirt)
;   0Ch = Bright Red highlight
;   06h = Brown (Hair, Mustache, Boots, Goomba body)
;   0Eh = Skin Peach/Yellow / Gold Coin
;   09h = Blue Overalls
;   0Fh = Pure White
; ============================================================================

; --- MARIO SPRITE (12x12) ---
sprite_mario:
    db 00h,00h,00h,0Ch,0Ch,0Ch,0Ch,0Ch,00h,00h,00h,00h
    db 00h,00h,0Ch,0Ch,0Ch,0Ch,0Ch,0Ch,0Ch,0Ch,0Ch,00h
    db 00h,00h,06h,06h,06h,0Eh,0Eh,06h,0Eh,00h,00h,00h
    db 00h,06h,0Eh,06h,0Eh,0Eh,0Eh,06h,0Eh,0Eh,0Eh,00h
    db 00h,06h,0Eh,06h,06h,0Eh,0Eh,0Eh,06h,06h,06h,00h
    db 00h,00h,06h,0Eh,0Eh,0Eh,0Eh,06h,06h,06h,00h,00h
    db 00h,00h,0Ch,0Ch,09h,0Ch,0Ch,09h,0Ch,0Ch,00h,00h
    db 00h,0Ch,0Ch,0Ch,09h,0Ch,0Ch,09h,0Ch,0Ch,0Ch,00h
    db 00h,0Eh,0Eh,09h,09h,0Eh,09h,09h,09h,0Eh,0Eh,00h
    db 00h,00h,09h,09h,09h,09h,09h,09h,09h,09h,00h,00h
    db 00h,00h,09h,09h,09h,00h,00h,09h,09h,09h,00h,00h
    db 00h,06h,06h,06h,00h,00h,00h,00h,06h,06h,06h,00h

; --- GOOMBA ENEMY SPRITE (12x12) ---
sprite_goomba:
    db 00h,00h,00h,00h,06h,06h,06h,06h,00h,00h,00h,00h
    db 00h,00h,00h,06h,06h,06h,06h,06h,06h,00h,00h,00h
    db 00h,00h,06h,06h,06h,06h,06h,06h,06h,06h,00h,00h
    db 00h,06h,06h,0Fh,01h,06h,06h,01h,0Fh,06h,06h,00h
    db 00h,06h,06h,0Fh,01h,06h,06h,01h,0Fh,06h,06h,00h
    db 06h,06h,06h,06h,06h,06h,06h,06h,06h,06h,06h,06h
    db 06h,06h,06h,06h,06h,06h,06h,06h,06h,06h,06h,06h
    db 00h,06h,06h,06h,06h,06h,06h,06h,06h,06h,06h,00h
    db 00h,00h,00h,0Eh,0Eh,0Eh,0Eh,0Eh,0Eh,00h,00h,00h
    db 00h,00h,00h,0Eh,0Eh,0Eh,0Eh,0Eh,0Eh,00h,00h,00h
    db 00h,00h,08h,08h,08h,00h,00h,08h,08h,08h,00h,00h
    db 00h,08h,08h,08h,08h,00h,00h,08h,08h,08h,08h,00h

; --- COIN SPRITE (12x12) ---
sprite_coin:
    db 00h,00h,00h,00h,0Eh,0Eh,0Eh,0Eh,00h,00h,00h,00h
    db 00h,00h,00h,0Eh,0Eh,0Fh,0Eh,0Eh,0Eh,00h,00h,00h
    db 00h,00h,0Eh,0Eh,0Fh,06h,06h,0Eh,0Eh,0Eh,00h,00h
    db 00h,00h,0Eh,0Eh,0Fh,06h,06h,0Eh,0Eh,0Eh,00h,00h
    db 00h,00h,0Eh,0Eh,0Fh,06h,06h,0Eh,0Eh,0Eh,00h,00h
    db 00h,00h,0Eh,0Eh,0Fh,06h,06h,0Eh,0Eh,0Eh,00h,00h
    db 00h,00h,0Eh,0Eh,0Fh,06h,06h,0Eh,0Eh,0Eh,00h,00h
    db 00h,00h,0Eh,0Eh,0Fh,06h,06h,0Eh,0Eh,0Eh,00h,00h
    db 00h,00h,00h,0Eh,0Eh,0Eh,0Eh,0Eh,0Eh,00h,00h,00h
    db 00h,00h,00h,00h,0Eh,0Eh,0Eh,0Eh,00h,00h,00h,00h
    db 00h,00h,00h,00h,00h,00h,00h,00h,00h,00h,00h,00h
    db 00h,00h,00h,00h,00h,00h,00h,00h,00h,00h,00h,00h

; ============================================================================
; LEVEL TILEMAPS (20 Columns x 16 Rows = 320 bytes per level)
; Tile Legend:
;   0 = Empty Sky
;   1 = Ground Block
;   2 = Brick Platform
;   3 = '?' Question Prize Block
;   4 = Green Pipe
;   5 = Collectible Coin
;   6 = Goal Flagpole
;   7 = Used Steel Block
; ============================================================================

; --- LEVEL 1: WORLD 1-1 OVERWORLD ---
level1_map:
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 ; Row 0 (HUD area)
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 ; Row 1
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 ; Row 2
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 ; Row 3
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 ; Row 4
    db 0,0,0,0,0,0,0,0,0,0,5,5,5,0,0,0,0,0,0,0 ; Row 5
    db 0,0,0,0,0,0,0,0,0,2,3,2,3,2,0,0,0,0,0,0 ; Row 6
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 ; Row 7
    db 0,0,0,0,0,5,0,0,0,0,0,0,0,0,0,5,5,0,0,6 ; Row 8
    db 0,0,0,0,2,3,2,0,0,0,0,0,0,0,2,2,2,0,0,6 ; Row 9
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,6 ; Row 10
    db 0,0,0,0,0,0,0,0,4,0,0,0,0,0,0,0,0,0,0,6 ; Row 11
    db 0,0,0,0,0,0,0,0,4,0,0,5,0,4,0,0,0,0,0,6 ; Row 12
    db 1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1 ; Row 13 (Main floor)
    db 1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1 ; Row 14
    db 1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1 ; Row 15

level1_enemies:
    ;  X,   Y,  VX, Active
    dw 90,  144,  1, 1
    dw 170, 144, -1, 1
    dw 160, 60,   1, 1
    dw 250, 144, -1, 1

; --- LEVEL 2: WORLD 1-2 UNDERGROUND CAVERN (Gaps & Elevated Platforms) ---
level2_map:
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 ; Row 0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 ; Row 1
    db 2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2 ; Row 2 (Underground brick ceiling)
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 ; Row 3
    db 0,0,0,0,0,0,0,0,0,0,0,5,5,5,0,0,0,0,0,0 ; Row 4
    db 0,0,0,0,0,0,0,0,0,0,2,2,3,2,2,0,0,0,0,0 ; Row 5
    db 0,0,0,0,0,0,5,5,0,0,0,0,0,0,0,0,0,0,0,0 ; Row 6
    db 0,0,0,0,0,2,3,3,2,0,0,0,0,0,0,0,5,0,0,6 ; Row 7
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2,2,2,0,6 ; Row 8
    db 0,0,0,5,0,0,0,0,0,0,0,5,5,0,0,0,0,0,0,6 ; Row 9
    db 0,0,2,2,2,0,0,0,0,0,2,2,2,2,0,0,0,0,0,6 ; Row 10
    db 0,0,0,0,0,0,0,4,0,0,0,0,0,0,0,0,0,0,0,6 ; Row 11
    db 0,0,0,0,0,0,0,4,0,0,0,0,0,0,0,0,0,0,0,6 ; Row 12
    db 1,1,1,1,1,0,0,1,1,1,0,0,0,1,1,1,1,1,1,1 ; Row 13 (Floor with deadly pits!)
    db 1,1,1,1,1,0,0,1,1,1,0,0,0,1,1,1,1,1,1,1 ; Row 14
    db 1,1,1,1,1,0,0,1,1,1,0,0,0,1,1,1,1,1,1,1 ; Row 15

level2_enemies:
    dw 96,  72,   1, 1
    dw 180, 48,  -1, 1
    dw 176, 108,  1, 1
    dw 240, 144, -1, 1

; --- LEVEL 3: WORLD 1-3 SKYTRESS CHALLENGE ---
level3_map:
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 ; Row 0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 ; Row 1
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 ; Row 2
    db 0,0,0,0,0,0,0,0,0,0,0,0,5,5,5,0,0,0,0,0 ; Row 3
    db 0,0,0,0,0,0,0,0,0,0,0,2,3,3,2,0,0,0,0,6 ; Row 4
    db 0,0,0,0,0,0,0,5,5,0,0,0,0,0,0,0,0,0,0,6 ; Row 5
    db 0,0,0,0,0,0,2,2,2,2,0,0,0,0,0,0,2,2,2,6 ; Row 6
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,6 ; Row 7
    db 0,0,0,5,5,0,0,0,0,0,0,0,5,5,0,0,0,0,0,6 ; Row 8
    db 0,0,2,3,2,0,0,0,0,0,0,2,2,2,2,0,0,0,0,6 ; Row 9
    db 0,0,0,0,0,0,0,5,5,0,0,0,0,0,0,0,0,0,0,6 ; Row 10
    db 0,0,0,0,0,0,2,2,2,0,0,0,0,0,0,0,4,0,0,6 ; Row 11
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,4,0,0,6 ; Row 12
    db 1,1,1,1,0,0,0,0,0,0,1,1,1,0,0,1,1,1,1,1 ; Row 13
    db 1,1,1,1,0,0,0,0,0,0,1,1,1,0,0,1,1,1,1,1 ; Row 14
    db 1,1,1,1,0,0,0,0,0,0,1,1,1,0,0,1,1,1,1,1 ; Row 15

level3_enemies:
    dw 112, 60,   1, 1
    dw 192, 36,  -1, 1
    dw 192, 96,   1, 1
    dw 275, 144, -1, 1
