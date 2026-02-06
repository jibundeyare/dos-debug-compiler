; console

jmp near 0100 ; OFFSET start

; data
include "lib\\str.h"

; #str_normal_char
db "normal character","$"

; #str_extended_char
db "extended character","$"

; #char
db 0
; #ext_char
db 0

; procs
include "lib\\str.asm"

; #start

; ax = 0
xor ax,ax

; call keyboard input
mov ah,1
int 21
; save character
mov [0100],al ; OFFSET char
; check if it's an extended character
cmp al,0
; goto is_normal_char if it's a normal character
jmp near 0100 ; CJMP jne is_normal_char

; #is_extended_char
; call keyboard input
mov ah,1
int 21
; save extended character
mov [0100],al ; OFFSET ext_char
; print message
call near 0100 ; OFFSET proc_print_crlf
mov dx,0100 ; OFFSET str_extended_char
call near 0100 ; OFFSET proc_print_asciz
call near 0100 ; OFFSET proc_print_crlf

; goto exit
jmp near 0100 ; OFFSET exit

; #is_normal_char
; print message
call near 0100 ; OFFSET proc_print_crlf
mov dx,0100 ; OFFSET str_normal_char
call near 0100 ; OFFSET proc_print_asciz
call near 0100 ; OFFSET proc_print_crlf

; #exit
mov ah,4C
mov al,0
int 21

