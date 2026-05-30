; ------------------------------------------------------------
; 3x3 Tic-Tac-Toe for emu8086
; Features:
;   1. Two-player mode.
;   2. Player vs computer mode with a simple AI.
;   3. Win/draw judgement.
;   4. Move history recording and step-by-step replay.
;
; Build/Run:
;   Open this file in emu8086, click Compile and Run.
; ------------------------------------------------------------

org 100h

jmp start

; -----------------------------
; Data area
; -----------------------------
board           db 9 dup(' ')
history_pos     db 9 dup(0)
history_mark    db 9 dup(0)
history_count   db 0
game_mode       db 1
current_player  db 'X'
target_mark     db 'X'
temp_result     db 'N'

win_lines db 0,1,2, 3,4,5, 6,7,8
          db 0,3,6, 1,4,7, 2,5,8
          db 0,4,8, 2,4,6

corners db 0,2,6,8
sides   db 1,3,5,7

msg_title       db '===== 3x3 TIC-TAC-TOE  (emu8086) =====',13,10,'$'
msg_menu        db 13,10
                db '1. Two players',13,10
                db '2. Player vs computer',13,10
                db '0. Exit',13,10,13,10
                db 'Choose mode: $'
msg_bad_menu    db 13,10,'Invalid choice. Press any key...',13,10,'$'
msg_mode_1      db 'Mode: Two players',13,10,'$'
msg_mode_2      db 'Mode: Player vs computer',13,10,'$'
msg_rule        db 'Player 1 = X, Player 2 / Computer = O',13,10
                db 'Input position number 1-9. ESC returns to menu.',13,10,13,10,'$'
msg_positions   db 'Positions:',13,10
                db ' 1 | 2 | 3',13,10
                db '---+---+---',13,10
                db ' 4 | 5 | 6',13,10
                db '---+---+---',13,10
                db ' 7 | 8 | 9',13,10,13,10,'$'
msg_board       db 'Board:',13,10,'$'
msg_turn        db 13,10,'Current player: $'
msg_input       db 13,10,'Input position (1-9): $'
msg_invalid     db 13,10,'Invalid position. Press any key...',13,10,'$'
msg_busy        db 13,10,'This position is occupied. Press any key...',13,10,'$'
msg_computer    db 13,10,'Computer is moving...',13,10,'$'
msg_x_win       db 13,10,'Result: X wins!',13,10,'$'
msg_o_win       db 13,10,'Result: O wins!',13,10,'$'
msg_draw        db 13,10,'Result: Draw!',13,10,'$'
msg_replay_ready db 13,10,'Press any key to replay move history...',13,10,'$'
msg_replay_title db '===== MOVE HISTORY REPLAY =====',13,10,'$'
msg_replay_step db 'Step $'
msg_replay_mark db ': player $'
msg_replay_pos  db ' -> position $'
msg_press_next  db 13,10,'Press any key for next step...',13,10,'$'
msg_back_menu   db 13,10,'Replay finished. Press any key to return to menu...',13,10,'$'
msg_sep         db '---+---+---',13,10,'$'
msg_row1        db ' 1   $'
msg_row2        db ' 2   $'
msg_row3        db ' 3   $'
msg_cell_sep    db ' | $'
msg_crlf        db 13,10,'$'

; -----------------------------
; Program entry
; -----------------------------
start:
    mov ax, cs
    mov ds, ax
    mov es, ax

main_menu:
    call clear_screen
    lea dx, msg_title
    call print_str
    lea dx, msg_menu
    call print_str

    call read_key
    cmp al, '1'
    je choose_two_players
    cmp al, '2'
    je choose_computer
    cmp al, '0'
    je exit_program

    lea dx, msg_bad_menu
    call print_str
    call read_key
    jmp main_menu

choose_two_players:
    mov game_mode, 1
    call play_game
    jmp main_menu

choose_computer:
    mov game_mode, 2
    call play_game
    jmp main_menu

exit_program:
    mov ax, 4C00h
    int 21h

; -----------------------------
; Main game loop
; -----------------------------
play_game proc near
    call init_game

game_loop:
    call draw_game_screen

    cmp game_mode, 2
    jne human_turn
    cmp current_player, 'O'
    jne human_turn

    lea dx, msg_computer
    call print_str
    call computer_move
    jmp after_move

human_turn:
    call human_move
    cmp al, 0FFh
    je end_game_no_replay

after_move:
    call check_state
    cmp al, 'N'
    je continue_game

    mov temp_result, al
    call draw_game_screen
    mov al, temp_result
    cmp al, 'X'
    je show_x_win
    cmp al, 'O'
    je show_o_win

    lea dx, msg_draw
    call print_str
    jmp finish_game

show_x_win:
    lea dx, msg_x_win
    call print_str
    jmp finish_game

show_o_win:
    lea dx, msg_o_win
    call print_str

finish_game:
    lea dx, msg_replay_ready
    call print_str
    call read_key
    call replay_history
    ret

continue_game:
    call switch_player
    jmp game_loop

end_game_no_replay:
    ret
play_game endp

; -----------------------------
; Initialization
; -----------------------------
init_game proc near
    call clear_board_only
    mov history_count, 0
    mov current_player, 'X'
    ret
init_game endp

clear_board_only proc near
    push cx
    push si

    mov cx, 9
    mov si, 0
clear_board_loop:
    mov board[si], ' '
    inc si
    loop clear_board_loop

    pop si
    pop cx
    ret
clear_board_only endp

; -----------------------------
; Human input
; Return AL = 0FFh if ESC is pressed.
; -----------------------------
human_move proc near
human_input_loop:
    lea dx, msg_input
    call print_str
    call read_key

    cmp al, 27
    je human_escape

    cmp al, '1'
    jb human_bad_input
    cmp al, '9'
    ja human_bad_input

    sub al, '1'
    mov bl, al
    mov bh, 0
    mov si, bx

    cmp board[si], ' '
    jne human_busy

    mov al, current_player
    mov board[si], al
    mov al, bl
    call record_move
    mov al, 0
    ret

human_bad_input:
    lea dx, msg_invalid
    call print_str
    call read_key
    call draw_game_screen
    jmp human_input_loop

human_busy:
    lea dx, msg_busy
    call print_str
    call read_key
    call draw_game_screen
    jmp human_input_loop

human_escape:
    mov al, 0FFh
    ret
human_move endp

; -----------------------------
; Computer AI
; Strategy order:
;   1. Win immediately if possible.
;   2. Block X's immediate win.
;   3. Take center.
;   4. Take a corner.
;   5. Take a side.
; -----------------------------
computer_move proc near
    call ai_best_move
    mov bl, al
    mov bh, 0
    mov si, bx
    mov board[si], 'O'
    mov al, bl
    call record_move
    ret
computer_move endp

ai_best_move proc near
    mov al, 'O'
    call find_winning_move
    cmp al, 0FFh
    jne ai_done

    mov al, 'X'
    call find_winning_move
    cmp al, 0FFh
    jne ai_done

    cmp board[4], ' '
    jne ai_try_corners
    mov al, 4
    jmp ai_done

ai_try_corners:
    lea si, corners
    mov cx, 4
ai_corner_loop:
    mov bl, [si]
    mov bh, 0
    cmp board[bx], ' '
    je ai_take_bl
    inc si
    loop ai_corner_loop

    lea si, sides
    mov cx, 4
ai_side_loop:
    mov bl, [si]
    mov bh, 0
    cmp board[bx], ' '
    je ai_take_bl
    inc si
    loop ai_side_loop

    mov bl, 0
ai_fallback_loop:
    cmp bl, 9
    jae ai_fallback_zero
    mov bh, 0
    cmp board[bx], ' '
    je ai_take_bl
    inc bl
    jmp ai_fallback_loop

ai_fallback_zero:
    mov al, 0
    jmp ai_done

ai_take_bl:
    mov al, bl

ai_done:
    ret
ai_best_move endp

; Input AL = target mark ('X' or 'O').
; Return AL = index 0-8, or 0FFh if no immediate winning move.
find_winning_move proc near
    mov target_mark, al
    mov bl, 0

fwm_loop:
    cmp bl, 9
    jae fwm_not_found

    mov bh, 0
    mov si, bx
    cmp board[si], ' '
    jne fwm_next

    mov al, target_mark
    mov board[si], al
    push bx
    call check_state
    mov temp_result, al
    pop bx
    mov bh, 0
    mov si, bx
    mov board[si], ' '

    mov al, temp_result
    cmp al, target_mark
    je fwm_found

fwm_next:
    inc bl
    jmp fwm_loop

fwm_found:
    mov al, bl
    ret

fwm_not_found:
    mov al, 0FFh
    ret
find_winning_move endp

; -----------------------------
; State judgement
; Return:
;   AL = 'X' if X wins
;   AL = 'O' if O wins
;   AL = 'D' if draw
;   AL = 'N' if game is not over
; -----------------------------
check_state proc near
    push bx
    push cx
    push dx
    push si

    lea si, win_lines
    mov cl, 8

check_line_loop:
    mov bl, [si]
    mov bh, 0
    mov al, board[bx]
    cmp al, ' '
    je check_next_line
    mov dl, al

    mov bl, [si + 1]
    mov bh, 0
    mov al, board[bx]
    cmp al, dl
    jne check_next_line

    mov bl, [si + 2]
    mov bh, 0
    mov al, board[bx]
    cmp al, dl
    jne check_next_line

    mov al, dl
    jmp check_done

check_next_line:
    add si, 3
    dec cl
    jnz check_line_loop

    mov si, 0
    mov cl, 9
draw_check_loop:
    cmp board[si], ' '
    je state_not_over
    inc si
    dec cl
    jnz draw_check_loop

    mov al, 'D'
    jmp check_done

state_not_over:
    mov al, 'N'

check_done:
    pop si
    pop dx
    pop cx
    pop bx
    ret
check_state endp

; -----------------------------
; History
; -----------------------------
record_move proc near
    push bx
    push si

    mov bl, history_count
    mov bh, 0
    mov si, bx
    mov history_pos[si], al
    mov al, current_player
    mov history_mark[si], al
    inc history_count

    pop si
    pop bx
    ret
record_move endp

replay_history proc near
    call clear_board_only
    mov bl, 0

replay_loop:
    mov al, history_count
    cmp bl, al
    jae replay_done

    mov bh, 0
    mov si, bx
    mov al, history_pos[si]
    mov ah, 0
    mov di, ax
    mov al, history_mark[si]
    mov board[di], al

    call clear_screen
    lea dx, msg_replay_title
    call print_str
    lea dx, msg_replay_step
    call print_str
    mov al, bl
    inc al
    call print_digit_al
    lea dx, msg_replay_mark
    call print_str
    mov al, history_mark[si]
    call print_char_al
    lea dx, msg_replay_pos
    call print_str
    mov al, history_pos[si]
    inc al
    call print_digit_al
    call newline
    call newline
    call print_board
    lea dx, msg_press_next
    call print_str
    call read_key

    inc bl
    jmp replay_loop

replay_done:
    lea dx, msg_back_menu
    call print_str
    call read_key
    ret
replay_history endp

; -----------------------------
; Display
; -----------------------------
draw_game_screen proc near
    call clear_screen
    lea dx, msg_title
    call print_str

    cmp game_mode, 1
    jne draw_mode_2
    lea dx, msg_mode_1
    call print_str
    jmp draw_common

draw_mode_2:
    lea dx, msg_mode_2
    call print_str

draw_common:
    lea dx, msg_rule
    call print_str
    lea dx, msg_positions
    call print_str
    lea dx, msg_board
    call print_str
    call print_board
    lea dx, msg_turn
    call print_str
    mov al, current_player
    call print_char_al
    call newline
    ret
draw_game_screen endp

print_board proc near
    lea dx, msg_row1
    call print_str
    mov al, board[0]
    call print_char_al
    lea dx, msg_cell_sep
    call print_str
    mov al, board[1]
    call print_char_al
    lea dx, msg_cell_sep
    call print_str
    mov al, board[2]
    call print_char_al
    call newline
    lea dx, msg_sep
    call print_str

    lea dx, msg_row2
    call print_str
    mov al, board[3]
    call print_char_al
    lea dx, msg_cell_sep
    call print_str
    mov al, board[4]
    call print_char_al
    lea dx, msg_cell_sep
    call print_str
    mov al, board[5]
    call print_char_al
    call newline
    lea dx, msg_sep
    call print_str

    lea dx, msg_row3
    call print_str
    mov al, board[6]
    call print_char_al
    lea dx, msg_cell_sep
    call print_str
    mov al, board[7]
    call print_char_al
    lea dx, msg_cell_sep
    call print_str
    mov al, board[8]
    call print_char_al
    call newline
    ret
print_board endp

clear_screen proc near
    mov ax, 0600h
    mov bh, 07h
    mov cx, 0000h
    mov dx, 184Fh
    int 10h

    mov ah, 02h
    mov bh, 0
    mov dx, 0000h
    int 10h
    ret
clear_screen endp

print_str proc near
    mov ah, 09h
    int 21h
    ret
print_str endp

print_char_al proc near
    push dx
    mov dl, al
    mov ah, 02h
    int 21h
    pop dx
    ret
print_char_al endp

print_digit_al proc near
    add al, '0'
    call print_char_al
    ret
print_digit_al endp

newline proc near
    lea dx, msg_crlf
    call print_str
    ret
newline endp

read_key proc near
    mov ah, 00h
    int 16h
    ret
read_key endp

switch_player proc near
    cmp current_player, 'X'
    jne switch_to_x
    mov current_player, 'O'
    ret

switch_to_x:
    mov current_player, 'X'
    ret
switch_player endp
