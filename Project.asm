; Atari Breakout - fixed for NASM (COM, org 100h)
bits 16
use16
org 100h                ; Define COM file origin

section .text
start:
    ; Set Video Mode 03h (80x25 Text Mode)
    mov ax, 0003h
    int 10h

    ; Hide Cursor
    mov ah, 01h
    mov cx, 2607h           ; Invisible cursor type
    int 10h

show_welcome:
    call clear_screen

    ; Display Welcome Text
    mov dh, 8               ; Row
    mov dl, 28              ; Col
    mov si, msg_welcome1
    call print_string_at

    mov dh, 10
    mov dl, 25
    mov si, msg_welcome2
    call print_string_at

    mov dh, 12
    mov dl, 28
    mov si, msg_welcome3
    call print_string_at

    mov dh, 14
    mov dl, 30
    mov si, msg_welcome4
    call print_string_at

wait_start:
    ; Wait for key press
    mov ah, 00h
    int 16h

    cmp al, 0Dh             ; Check for ENTER key
    jne near check_esc_wait
    jmp near init_game

check_esc_wait:
    cmp al, 1Bh             ; Check for ESC key
    jne near wait_start

exit_dos_fix:
    jmp near exit_dos       ; near jump to exit

init_game:
    call clear_screen

    ; Reset Variables
    mov word [score_val], 0
    mov word [lives_val], 3
    mov word [ball_x], 40
    mov word [ball_y], 20
    mov word [ball_dx], 1
    mov word [ball_dy], -1 ; Start moving up
    mov word [paddle_x], 35

    call draw_ui        ; Draw Score/Lives labels
    call draw_bricks    ; Draw the 4 rows of bricks

    ; Start Main Loop
    jmp near game_loop

; ------------------------------------------------------------------------
; MAIN GAME LOOP
; ------------------------------------------------------------------------
game_loop:
    ; 1. DELAY (Control Game Speed)
    mov ah, 86h
    mov cx, 0
    mov dx, 0C000h      ; Delay amount
    int 15h

    ; 2. ERASE OLD OBJECTS
    call erase_ball
    call erase_paddle

    ; 3. INPUT HANDLING (Keyboard Interrupt)
    mov ah, 01h         ; Check for keystroke
    int 16h
    jz near no_key_press_jmp    ; Use near jump handler

    mov ah, 00h         ; Get key
    int 16h

    cmp al, 1Bh         ; ESC key?
    jne near check_arrows_loop
    jmp near show_welcome    ; near jump for safety

check_arrows_loop:
    cmp ah, 4Bh         ; Left Arrow Scancode
    je near move_left
    cmp ah, 4Dh         ; Right Arrow Scancode
    je near move_right
    jmp near no_key_press_jmp

move_left:
    cmp word [paddle_x], 0
    jle near no_key_press_jmp
    ; Increase paddle speed to 4
    dec word [paddle_x]
    dec word [paddle_x]
    dec word [paddle_x]
    dec word [paddle_x] 
    jmp near no_key_press_jmp

move_right:
    mov ax, [paddle_x]
    add ax, [paddle_w]
    cmp ax, 80
    jge near no_key_press_jmp
    ; Increase paddle speed to 4
    inc word [paddle_x]
    inc word [paddle_x]
    inc word [paddle_x]
    inc word [paddle_x]
    jmp near no_key_press_jmp

no_key_press_jmp:
    jmp near no_key_press_handler ; Use a handler for the common jump target

no_key_press_handler:
    ; Clamp Paddle X if it went out of bounds
    cmp word [paddle_x], 0
    jge near check_right_bound
    mov word [paddle_x], 0
check_right_bound:
    mov ax, [paddle_x]
    add ax, [paddle_w]
    cmp ax, 80
    jle near move_ball_logic
    mov ax, 80
    sub ax, [paddle_w]
    mov [paddle_x], ax

; ------------------------------------------------------------------------
; PHYSICS ENGINE
; ------------------------------------------------------------------------
move_ball_logic:
    ; Update Ball Positions
    mov ax, [ball_x]
    add ax, [ball_dx]
    mov [ball_x], ax

    mov ax, [ball_y]
    add ax, [ball_dy]
    mov [ball_y], ax

    ; -- COLLISION: WALLS --
    ; Left Wall
    cmp word [ball_x], 0
    jg near check_right_wall
    mov word [ball_x], 1
    neg word [ball_dx]
    call sound_wall
    jmp near check_vertical_bounce

check_right_wall:
    cmp word [ball_x], 79
    jl near check_vertical_bounce
    mov word [ball_x], 78
    neg word [ball_dx]
    call sound_wall

check_vertical_bounce:
    ; -- COLLISION: CEILING --
    cmp word [ball_y], 2         ; Below score/lives area (Y=0,1 are HUD)
    jg near check_paddle_hit_jmp

    mov word [ball_y], 3
    neg word [ball_dy]
    call sound_wall
    jmp near check_bricks_jmp

check_paddle_hit_jmp:
    jmp near check_paddle_hit

check_paddle_hit:
    mov ax, [ball_y]
    cmp ax, [paddle_y]
    jne near check_floor_jmp         ; If not at paddle height, check floor

    ; Check X range of paddle
    mov ax, [ball_x]
    cmp ax, [paddle_x]
    jl near check_floor_jmp          ; Ball is to the left of paddle

    mov bx, [paddle_x]
    add bx, [paddle_w]
    cmp ax, bx
    jge near check_floor_jmp         ; Ball is to the right of paddle

    ; HIT PADDLE!
    neg word [ball_dy]           ; Bounce up
    mov word [ball_y], 22        ; Reset Y slightly above paddle to prevent sticking
    call sound_paddle

    ; Angle Logic: Change DX based on where it hit
    mov ax, [ball_x]
    sub ax, [paddle_x]           ; Get relative hit position (0 to paddle_w-1)

    cmp ax, 3                    ; Left side (0,1,2,3)
    jle near set_angle_left
    cmp ax, 6                    ; Right side (6,7,8)
    jge near set_angle_right
    ; Center hit: 90 degrees (DX=0)
    mov word [ball_dx], 0
    jmp near check_bricks_jmp

set_angle_left:
    mov word [ball_dx], -1
    jmp near check_bricks_jmp

set_angle_right:
    mov word [ball_dx], 1
    jmp near check_bricks_jmp

check_floor_jmp:
    jmp near check_floor

check_floor:
    cmp word [ball_y], 24        ; Check if ball went below screen (Y=24 is below the play area)
    jl near check_bricks_jmp

    ; Lose Life
    dec word [lives_val]
    call sound_lose_life

    ; Check lives and either reset or game over
    cmp word [lives_val], 0
    jg near reset_ball_near_jump

    ; If lives = 0, go to game over
    jmp near game_over_screen_jump

reset_ball_near_jump:
    jmp near reset_ball_far_jump

reset_ball_far_jump:
    ; Reset Ball position after losing life
    mov word [ball_x], 40
    mov word [ball_y], 20
    mov word [ball_dx], 1
    mov word [ball_dy], 0 ; Ball is stopped, ready for launch
    call update_hud     ; Update the lives display immediately
    jmp near wait_launch_loop

; ------------------------------------------------------------------------
; RE-LAUNCH WAIT AFTER LOSING LIFE
; ------------------------------------------------------------------------
wait_launch_loop:
    ; Draw the objects in their reset state (Ball and Paddle)
    call draw_paddle
    call draw_ball
    call update_hud ; Ensure lives count is updated

    ; Wait for key press
    mov ah, 00h
    int 16h

    ; Check for ESC key (1Bh)
    cmp al, 1Bh
    je near show_welcome ; Go to welcome screen

    ; Check for ENTER key (0Dh) or SPACE (20h)
    cmp al, 0Dh
    je near launch_ball
    cmp al, 20h
    jne near wait_launch_loop ; Wait for ENTER, SPACE, or ESC

launch_ball:
    ; Launch Ball UP
    mov word [ball_dy], -1 ; Start moving up

    ; Continue the game loop
    jmp near game_loop

check_bricks_jmp:
    jmp near check_bricks

; ------------------------------------------------------------------------
; COLLISION: BRICKS
; ------------------------------------------------------------------------
check_bricks:
    ; Bricks are only between Y=2 and Y=5
    mov ax, [ball_y]
    cmp ax, 2
    jl near draw_frame_jmp
    cmp ax, 5
    jg near draw_frame_jmp

    ; Calculate Video Memory Address based on ball_y and ball_x
    mov ax, 0B800h
    mov es, ax

    mov ax, [ball_y]
    mov bx, 80
    mul bx              ; AX <- AX * BX, result in DX:AX
    add ax, [ball_x]
    shl ax, 1           ; Multiply by 2 (char + attr)
    mov di, ax          ; DI now points to the ball's current cell in VRAM

    ; Check 1: Direct Hit (Center)
    mov al, [es:di]     ; Read character at ball position
    cmp al, ' '         ; Is it empty space?
    jne near collision_detected ; If not space, collision!

    ; Check 2: Horizontal Side Hit (Check next cell in direction of movement)
    mov ax, [ball_dx]   ; Check direction of X movement
    cmp ax, 0
    je near draw_frame_jmp ; If DX=0, only center cell matters

    mov bx, di          ; Save center DI

    ; Adjust DI to check the cell the ball is moving *towards* horizontally
    cmp ax, 1           ; Moving right (DX=1)?
    je near check_right_brick

check_left_brick:
    sub di, 2           ; Check cell to the left (char + attr = 2 bytes)
    jmp near check_side_collision

check_right_brick:
    add di, 2           ; Check cell to the right

check_side_collision:
    mov al, [es:di]     ; Read character at the side cell
    cmp al, ' '         ; Is it empty space?
    mov di, bx          ; Restore DI to center for the collision routine
    je near draw_frame_jmp ; If side is space, no collision

    jmp near collision_detected ; If we are here, we hit a brick (Side)

collision_detected:
    ; --- PROCESS COLLISION ---
    ; 1. Remove the brick (center DI restored)
    mov byte [es:di], ' ' ; Remove Brick

    ; 2. Determine Bounce Direction
    cmp word [ball_dy], 0 ; Ball must reverse Y direction if non-zero
    jne near vertical_bounce

    ; If DY=0, collision must be horizontal
    jmp near horizontal_bounce

vertical_bounce:
    ; Move the ball out of the collision cell vertically to prevent sticking.
    cmp word [ball_dy], 1
    je near bounce_downwards_brick

    ; Ball was moving up (dy=-1). Fix Y position below the brick.
    mov ax, [ball_y]
    inc ax
    mov [ball_y], ax
    jmp near apply_y_bounce

bounce_downwards_brick:
    ; Ball was moving down (dy=1). Fix Y position above the brick.
    mov ax, [ball_y]
    dec ax
    mov [ball_y], ax

apply_y_bounce:
    neg word [ball_dy]    ; Reverse vertical direction
    jmp near bounce_logic_end

horizontal_bounce:
    ; Ball must reverse X direction (DX)
    neg word [ball_dx]

    ; Move the ball out of the collision cell horizontally
    cmp word [ball_dx], 0 ; After negation, check new DX
    jg near move_right_brick

    ; New DX is -1 (moving left). Move ball 1 step left (dec X)
    mov ax, [ball_x]
    dec ax
    mov [ball_x], ax
    jmp near bounce_logic_end

move_right_brick:
    ; New DX is 1 (moving right). Move ball 1 step right (inc X)
    mov ax, [ball_x]
    inc ax
    mov [ball_x], ax

bounce_logic_end:
    inc word [score_val]  ; Update Score
    call sound_brick

    ; Check Win Condition (4 rows * 80 bricks = 320)
    mov ax, [score_val]
    cmp ax, 320
    jl near continue_game_after_brick_near_jump

    ; If score >= 320, go to win screen
    jmp near win_screen_jump

continue_game_after_brick_near_jump:
    jmp near draw_frame_jmp

draw_frame_jmp:
    jmp near draw_frame

draw_frame:
    ; 4. DRAW NEW FRAME
    call draw_paddle
    call draw_ball
    call update_hud

    jmp near game_loop

; ------------------------------------------------------------------------
; END SCREENS (JUMP TARGETS)
; ------------------------------------------------------------------------
game_over_screen_jump:
    jmp near game_over_screen

win_screen_jump:
    jmp near win_screen

game_over_screen:
    call clear_screen
    mov dh, 12
    mov dl, 28
    mov si, msg_lose
    call print_string_at
    call sound_lose_life
    jmp near wait_start

win_screen:
    call clear_screen
    mov dh, 12
    mov dl, 28
    mov si, msg_win
    call print_string_at
    call sound_win
    jmp near wait_start

exit_dos:
    ; Restore video mode and exit
    mov ax, 0003h
    int 10h
    mov ah, 4Ch
    int 21h

; ======================================================================
; SUBROUTINES
; ======================================================================

; --- Draw Bricks ---
draw_bricks:
    mov ax, 0B800h
    mov es, ax

    ; Row 1 (Y=2): Red (Attr 0x4)
    mov di, 2 * 80 * 2
    mov cx, 80
    mov al, 219
    mov ah, 04h ; Red foreground
    rep stosw

    ; Row 2 (Y=3): Brown/Orange (Attr 0x6)
    mov di, 3 * 80 * 2
    mov cx, 80
    mov al, 219
    mov ah, 06h ; Brown/Orange foreground
    rep stosw

    ; Row 3 (Y=4): Green (Attr 0x2)
    mov di, 4 * 80 * 2
    mov cx, 80
    mov al, 219
    mov ah, 02h ; Green foreground
    rep stosw

    ; Row 4 (Y=5): Yellow (Attr 0xE)
    mov di, 5 * 80 * 2
    mov cx, 80
    mov al, 219
    mov ah, 0Eh ; Yellow foreground
    rep stosw
    ret

; --- Draw Paddle ---
draw_paddle:
    mov dh, byte [paddle_y]
    mov dl, byte [paddle_x]
    mov ah, 02h
    mov bh, 0
    int 10h

    mov cx, [paddle_w]
    mov ah, 09h
    mov al, 223
    mov bl, 1Fh ; White character on Blue background
    mov bh, 0
    int 10h
    ret

erase_paddle:
    mov dh, byte [paddle_y]
    mov dl, byte [paddle_x]
    mov ah, 02h
    mov bh, 0
    int 10h

    mov cx, [paddle_w]
    mov ah, 09h
    mov al, ' '
    mov bl, 00h ; Black on Black (Erase)
    int 10h
    ret

; --- Draw Ball ---
draw_ball:
    mov dh, byte [ball_y]
    mov dl, byte [ball_x]
    mov ah, 02h
    mov bh, 0
    int 10h

    mov ah, 09h
    mov al, 'O'
    mov bl, 0Fh ; White on Black
    mov cx, 1
    int 10h
    ret

erase_ball:
    mov dh, byte [ball_y]
    mov dl, byte [ball_x]
    mov ah, 02h
    mov bh, 0
    int 10h

    mov ah, 09h
    mov al, ' '
    mov bl, 00h ; Black on Black (Erase)
    mov cx, 1
    int 10h
    ret

; --- Convert 16-bit number in AX to 5-digit ASCII string at 'score_ascii' ---
bin_to_ascii:
    push ax
    push bx
    push cx
    push dx
    push si

    mov cx, 5                   ; Prepare for 5 digits (max score 320 uses 3 digits)
    lea si, [score_ascii + 4]   ; Start filling from the last digit (right)
    mov bx, 10                  ; Divisor

conversion_loop:
    xor dx, dx                  ; clear DX before DIV
    div bx                      ; AX = AX/10, DX = remainder
    add dl, '0'                 ; Convert remainder to ASCII
    mov [si], dl                ; Store digit
    dec si
    loop conversion_loop        ; Repeat 5 times

    ; Trim leading zeros/pad with spaces
    lea si, [score_ascii]
    mov cx, 4                   ; Check first 4 digits for leading zeros

pad_loop:
    cmp byte [si], '0'
    jne done_padding            ; Stop padding if we hit a non-zero digit
    cmp si, score_ascii + 4     ; Don't pad the last digit
    je done_padding
    mov byte [si], ' '          ; Replace '0' with ' '
    inc si
    loop pad_loop

done_padding:
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; --- Update HUD ---
update_hud:
    ; Print Score Label
    mov dh, 0
    mov dl, 1
    mov si, msg_score
    call print_string_at

    ; Convert and Print Score Value (up to 5 digits)
    mov ax, [score_val]
    call bin_to_ascii
    mov si, score_ascii

    ; Set cursor position for score value
    mov dh, 0
    mov dl, 8 ; Position after "Score: "
    call print_string_at ; SI already points to score_ascii

    ; Print Lives Label
    mov dh, 0
    mov dl, 70
    mov si, msg_lives
    call print_string_at

    ; Print Lives Value (single digit)
    mov dh, 0
    mov dl, 77 ; Position after "Lives: "
    mov ah, 02h ; Set Cursor
    mov bh, 0
    int 10h

    mov ax, [lives_val]
    add al, '0'
    mov ah, 0Eh
    int 10h
    ret

draw_ui:
    call update_hud
    mov ax, 0B800h
    mov es, ax
    mov di, 160 ; Start of the separator line (Y=1)
    mov cx, 80
    mov ax, 07CDh ; Character 205 (Double horizontal line) with attribute 07 (white on black)
    rep stosw
    ret

; --- Utilities ---
clear_screen:
    ; Mode 03h (80x25 text)
    mov ax, 0003h
    int 10h
    ; Hide Cursor
    mov ah, 01h
    mov cx, 2607h
    int 10h
    ret

print_string_at:
    ; DH, DL = Row/Col, SI = String address
    mov ah, 02h
    mov bh, 0
    int 10h
print_loop:
    lodsb
    cmp al, 0
    je print_done
    ; Print character (AH=0Eh, AL=char, BH=page, BL=color - default is white)
    mov ah, 0Eh
    int 10h
    jmp print_loop
print_done:
    ret

; ------------------------------------------------------------------------
; SOUND EFFECTS
; ------------------------------------------------------------------------
sound_paddle:
    mov bx, 1500
    jmp near play_beep
sound_wall:
    mov bx, 1000
    jmp near play_beep
sound_brick:
    mov bx, 2000
    jmp near play_beep
sound_lose_life:
    mov bx, 500
    jmp near play_beep
sound_win:
    mov bx, 3000
    jmp near play_beep

play_beep:
    push ax
    push bx
    push cx
    push dx
    push bp ; Save all registers used

    ; Set up Timer 2 for sound frequency
    mov al, 182
    out 43h, al
    mov ax, bx
    out 42h, al
    mov al, ah
    out 42h, al

    ; Enable Speaker
    in al, 61h
    or al, 03h
    out 61h, al

    ; Wait/Delay (Duration of Beep)
    mov cx, 00h
    mov dx, 0A000h ; Shorter duration for quick hits
    mov ah, 86h
    int 15h

    ; Disable Speaker
    in al, 61h
    and al, 0FCh
    out 61h, al

    pop bp
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; ======================================================================
; DATA (mutable variables and strings)
; Put data at the end of the file for easier layout.
; ======================================================================
section .data
    ; Game State
    paddle_x          dw  35      ; Paddle starting X position (0-79)
    paddle_y          dw  23      ; Paddle Y position (fixed near bottom)
    paddle_w          dw  9       ; Paddle width in characters

    ball_x            dw  40      ; Ball X position
    ball_y            dw  20      ; Ball Y position
    ball_dx           dw  1       ; Ball X velocity (1, 0, or -1)
    ball_dy           dw  -1      ; Ball Y velocity (1 or -1) ; Start moving UP

    ; Starting game stats
    score_val         dw  0
    lives_val         dw  3       ; fixed: comment must use ';' not parentheses

    ; Strings
    msg_welcome1      db '*** ATARI BREAKOUT ***', 0
    msg_welcome2      db 'Controls: Left/Right Arrows', 0
    msg_welcome3      db 'Press ENTER to Start', 0
    msg_welcome4      db 'Press ESC to Exit', 0
    msg_score         db 'Score: ', 0
    msg_lives         db 'Lives: ', 0
    msg_win           db 'YOU WIN! ALL BRICKS CLEARED.', 0
    msg_lose          db 'GAME OVER! (0 Lives Left)', 0

    ; New variable for score display (5 digits max for generic use)
    score_ascii       db '     ', 0 ; 5 spaces + null terminator