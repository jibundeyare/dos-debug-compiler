; dollar
;
; how to get the current IP (instruction pointer)

; #foo
; e8 00 00		call rel8	; call next offset
; 58			pop ax		; ax = ip
; 2d 03 00		sub ax,3	; ax = offset of foo
; or
; 05 04 00		add ax,4	; ax = offset of bar
; #bar

jmp near 0100 ; OFFSET start

; data
include "lib\\str.h"

; procs
include "lib\\str.asm"

; #start

; call next offset
call near 0100 ; OFFSET dollar
; #dollar
pop ax ; ax = ip
sub ax,3 ; ax = offset of #start
; add ax,4 ; ax = offset of print_ax

; #print_ax
call near 0100 ; OFFSET proc_print_dec_number
call near 0100 ; OFFSET proc_print_crlf

; #exit
mov ah,4C
mov al,0
int 21

