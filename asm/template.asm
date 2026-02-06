; template

jmp near 0100 ; OFFSET start

; data
include "lib\\str.h"

; #message1
db "Template","$"

; procs
include "lib\\str.asm"

; #proc_print_template
; inputs: none
; outputs: none
; destroyed registers: none
; sub calls: none
;
; save ax
push ax
; ...
; restore ax
pop ax
ret
; endp

; #start

; print message1
mov dx,0100 ; OFFSET message1
call near 0100 ; OFFSET proc_print_asciz
call near 0100 ; OFFSET proc_print_crlf

; #exit
mov ah,4C
mov al,0
int 21

