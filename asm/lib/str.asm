; #proc_print_crlf
; inputs: none
; outputs: none
; destroyed registers: none
; sub calls: none
;
; save ax, dx
push ax
push dx
; print CR
mov ah,09
mov dx,0100 ; OFFSET CR
int 21
; print LF
mov dx,0100 ; OFFSET LF
int 21
; restore dx,ax
pop dx
pop ax
ret
; endp

; #proc_print_asciz
; inputs:
; - dx: offset of the asciz string to print
; outputs: none
; destroyed registers: none
; sub calls: none
;
; save ax
push ax
; print message
mov ah,09
int 21
; restore ax
pop ax
ret
; endp

; #proc_print_dec_digit
; inputs:
; - al: digit to print
; outputs: none
; destroyed registers: none
; sub calls: none
;
; save ax, dx
push ax
push dx
; dx = 0
xor dx,dx
; dl = 9
mov dl,al
; dx += hex(48)
add dl,30
; print dl
mov ah,2
int 21
; restore dx, ax
pop dx
pop ax
ret
; endp

; #proc_print_dec_number
; inputs:
; - ax: digit to print
; outputs: none
; destroyed registers: none
; sub calls: proc_print_dec_digit
;
; save ax, bx, cx
push ax
push bx
push cx
push dx
; cx = 0
xor cx,cx
; bx = hex(10)
mov bx,a
; #div_mod
; dx = 0
xor dx,dx
; ax, dx = divmod(dx * 10 + ax, bx)
; ax = quotient
; dx = remainder
div bx
; push rightmost digit on the stack
push dx
; cx += 1
inc cx
; if ax == 0
cmp ax,0
jmp near 0100 ; CJMP jnz div_mod
; #print_digits
; restore digits
pop ax
call near 0100 ; OFFSET proc_print_dec_digit
; goto print_digits if cx != 0
jmp near 0100 ; CJMP loop print_digits
; restore dx, cx, bx, ax
pop dx
pop cx
pop bx
pop ax
ret
; endp

