; args
;
; offset 80 cli_args_len contains the length of the command line arguments
; offset 81 cli_args contains the command line arguments
;
; cli arg maximum size in the PSP is 127 bytes
; But when testing for a size lower or equal to 126, only a maximum of 74 bytes (1 space + 73 caracters) can be printed

jmp near 0100 ; OFFSET start

; data
include "lib\\str.h"

; a string of 127 bytes
; #cli_args_str
db "0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000","$"

; procs
include "lib\\str.asm"

; #start

; cx = 0
xor cx,cx
; cl = cli_args_len
mov cl,byte ptr [80]
; if cl <= 126
cmp cx,007E
jmp near 0100 ; CJMP jnle exit

; #method1
; cli_args_str = cli_args
mov si,81
mov di,0100 ; OFFSET cli_args_str
rep movsb
; cli_args_str += '$'
mov byte ptr [di],24
; print(cli_args_str)
mov dx,0100 ; OFFSET cli_args_str
call near 0100 ; OFFSET proc_print_asciz
call near 0100 ; OFFSET proc_print_crlf
;
; cx = 0
xor cx,cx
; cl = cli_args_len
mov cl,byte ptr [80]

; #method2
; write cl bytes to stdout starting at dx
mov ah,40
mov bx,1 ; 1 == stdout_handle
mov dx,81 ; 81 == offset(cli_args)
int 21

; #exit
mov ah,4C
mov al,0
int 21

