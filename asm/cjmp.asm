; template

jmp near 0100 ; OFFSET start

; data
include "lib\\str.h"

; procs
include "lib\\str.asm"

; #start

; ax = 1
mov ax,1
; ax -= 1
sub ax,1

; we want to do something if the value is non zero
; and do nothing if the value is zero

; if zero then exit
jmp near 0100 ; CJMP jz exit
; else do some action
jmp near 0100 ; OFFSET do_some_action

; #do_some_action
; ...

; #exit
mov ah,4C
mov al,0
int 21

