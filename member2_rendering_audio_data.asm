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
