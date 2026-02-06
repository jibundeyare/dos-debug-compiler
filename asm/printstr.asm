; printstr

jmp near 0100 ; OFFSET start

; data
include "lib\\str.h"

; #message1
db "Lorem","$"
; #message2
db "Bar","$"
; #message3
db "Baz","$"

; procs
include "lib\\str.asm"

; #start

mov dx,0100 ; OFFSET message1
call near 0100 ; OFFSET proc_print_asciz
call near 0100 ; OFFSET proc_print_crlf
mov dx,0100 ; OFFSET message2
call near 0100 ; OFFSET proc_print_asciz
call near 0100 ; OFFSET proc_print_crlf
mov dx,0100 ; OFFSET message3
call near 0100 ; OFFSET proc_print_asciz

; #exit
mov ah,4C
mov al,0
int 21

