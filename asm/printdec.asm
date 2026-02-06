; printdec
;
; This program prints an integer in a decimal base

jmp near 0100 ; OFFSET start

; data
include "lib\\str.h"

; procs
include "lib\\str.asm"

; #start

; ax = 0
xor ax,ax
; al = 1
mov al,1
; print al
call near 0100 ; OFFSET proc_print_dec_digit
; print CR LF
call near 0100 ; OFFSET proc_print_crlf

; ax = 0
xor ax,ax
; ax = hex(126)
mov ax,7E
; print ax
call near 0100 ; OFFSET proc_print_dec_number
; print CR LF
call near 0100 ; OFFSET proc_print_crlf

; #exit
mov ah,4C
mov al,0
int 21

