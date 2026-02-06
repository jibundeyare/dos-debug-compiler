; file exists

jmp near 0100 ; OFFSET start

; data
include "lib\\str.h"

; #str_ok
db "ok","$"

; #str_not_ok
db "not ok","$"

; dta = disk transfer address
; #dta
; 21 bytes
db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
; #file_attribute
db 0
; #file_time
dw 0
; #file_date
dw 0
; #file_size
; dw 0
dw 0,0
; #file_name_ext
; 13 bytes
db "????????.???",0

; #search
; 64 bytes maximum
db "test.com",0
; db "foo.txt",0

; #attribute
dw 0

; #ext_error
dw 0
; #error_class
db 0
; #error_action
db 0
; #error_location
db 0

; procs
include "lib\\str.asm"

; #start

; dx = dta offset
mov dx,0100 ; OFFSET dta

; call set dta
mov ah,1a
int 21

; dx = search offset
mov dx,0100 ; OFFSET search

; cx = attribute value
mov cx,[0100] ; OFFSET attribute

; call find first matching file
mov ah,4e
int 21

; if no carry goto ok
jmp near 0100 ; CJMP jnc ok

; #error

; get_extended_error
; save registers
push dx
push si
push di
push es
push ds

; call get extended error
mov ah,59
; version 0 information
mov bx,0
int 21

; restore registers
pop ds
pop es
pop di
pop si
pop dx

mov [0100],ax ; OFFSET ext_error
mov [0100],bh ; OFFSET error_class
mov [0100],bl ; OFFSET error_action
mov [0100],cl ; OFFSET error_location

; ax = 0
xor ax,ax

; 08 = Not found, file/item not found
mov al,bh ; OFFSET error_class

call near 0100 ; OFFSET proc_print_dec_number
call near 0100 ; OFFSET proc_print_crlf

; print str_not_ok
mov dx,0100 ; OFFSET str_not_ok
call near 0100 ; OFFSET proc_print_asciz
call near 0100 ; OFFSET proc_print_crlf
jmp near 0100 ; OFFSET exit

; #ok
; print str_ok
mov dx,0100 ; OFFSET str_ok
call near 0100 ; OFFSET proc_print_asciz
call near 0100 ; OFFSET proc_print_crlf

; #exit
mov ah,4C
mov al,0
int 21

