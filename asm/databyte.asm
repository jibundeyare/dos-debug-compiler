; databyte

jmp near 0100 ; OFFSET start

; data
include "lib\\str.h"

; #message1
db "" ; STR$ "A" 10

; #message2
db "" ; STRZ "Z" 10

; #message3
db "" ; STR 41 10

; procs
include "lib\\str.asm"

; #start

; print message1
mov dx,0100 ; OFFSET message1
call near 0100 ; OFFSET proc_print_asciz
call near 0100 ; OFFSET proc_print_crlf

; #exit
mov ah,4C
mov al,0
int 21

