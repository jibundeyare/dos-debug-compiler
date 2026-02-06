; Bresenham line algorithm
;
; This is the full version of the algorithm (usable with the full
; trigonometric circle).
;
; [Bresenham's line algorithm - Wikipedia](https://en.wikipedia.org/wiki/Bresenham%27s_line_algorithm)
; plotLine(x0, y0, x1, y1)
;     dx = abs(x1 - x0)
;     sx = x0 < x1 ? 1 : -1
;     dy = -abs(y1 - y0)
;     sy = y0 < y1 ? 1 : -1
;     error = dx + dy
;
;     while true
;         plot(x0, y0)
;         e2 = 2 * error
;         if e2 >= dy
;             if x0 == x1 break
;             error = error + dy
;             x0 = x0 + sx
;         end if
;         if e2 <= dx
;             if y0 == y1 break
;             error = error + dx
;             y0 = y0 + sy
;         end if
;     end while

jmp near 0100 ; OFFSET start

; #data

include "lib\\draw.h"

; #x0
dw 0
; #y0
dw 0
; #x1
dw 0
; #y1
dw 0
; #delta_x
dw 0
; #delta_y
dw 0
; #x
dw 0
; #y
dw 0
; #sign_x
dw 0
; #sign_y
dw 0
; #error
dw 0
; #distance
dw 0
; #color
db 0

; #code

; #proc_draw_line
; inputs: none
; outputs: none
; destroyed registers: none
; sub calls: none

; #get_delta_x
; if x0 < x1 delta_x = x1 - x0
; ax = x0
mov ax,[0100] ; OFFSET x0
; bx = x1
mov bx,[0100] ; OFFSET x1
cmp ax,bx
jmp near 0100 ; CJMP jnl swap_x
; delta_x = x1 - x0
sub bx,ax
mov word ptr [0100],bx ; OFFSET delta_x
; sign_x is positive
; sign_x = 1
mov word ptr [0100],1 ; OFFSET sign_x
; goto get_delta_x_end
jmp 0100 ; OFFSET get_delta_x_end

; #swap_x
; delta_x = x0 - x1
sub ax,bx
mov word ptr [0100],ax ; OFFSET delta_x
; sign_x is negative
; sign_x = 0
mov word ptr [0100],0 ; OFFSET sign_x
; #get_delta_x_end

; #get_delta_y
; if y0 < y1 delta_y = y1 - y0
; ax = y0
mov ax,[0100] ; OFFSET y0
; bx = y1
mov bx,[0100] ; OFFSET y1
cmp ax,bx
jmp near 0100 ; CJMP jnl swap_y
; delta_y = y1 - y0
sub bx,ax
; delta_y = -delta_y
neg bx
mov word ptr [0100],bx ; OFFSET delta_y
; sign_y is positive
; sign_y = 1
mov word ptr [0100],1 ; OFFSET sign_y
; goto get_delta_y_end
jmp 0100 ; OFFSET get_delta_y_end

; #swap_y
; delta_y = y0 - y1
sub ax,bx
; delta_y = -delta_y
neg ax
mov word ptr [0100],ax ; OFFSET delta_y
; sign_y is negative
; sign_y = 0
mov word ptr [0100],0 ; OFFSET sign_y
; #get_delta_y_end

; x = x0
mov ax,[0100] ; OFFSET x0
mov word ptr [0100],ax ; OFFSET x

; y = y0
mov ax,[0100] ; OFFSET y0
mov word ptr [0100],ax ; OFFSET y

; error = delta_x + delta_y
; error = delta_x
mov ax,[0100] ; OFFSET delta_x
mov word ptr [0100],ax ; OFFSET error
; error += delta_y
mov ax,[0100] ; OFFSET delta_y
add word ptr [0100],ax ; OFFSET error

; #while_true

; draw a pixel
mov ah,0c
mov cx,[0100] ; OFFSET x
mov dx,[0100] ; OFFSET y
mov al,[0100] ; OFFSET color
int 10

; distance = 2 * error
; distance = error
mov ax,[0100] ; OFFSET error
mov word ptr [0100],ax ; OFFSET distance
; distance += error
add word ptr [0100],ax ; OFFSET distance

; if distance < delta_y goto dec_x_end
mov ax,[0100] ; OFFSET distance
mov bx,[0100] ; OFFSET delta_y
cmp ax,bx
jmp near 0100 ; CJMP jl dec_x_end

; if x == x1 break
mov ax,[0100] ; OFFSET x
mov bx,[0100] ; OFFSET x1
cmp ax,bx
jmp near 0100 ; CJMP je while_true_end

; error += delta_y
mov ax,[0100] ; OFFSET delta_y
add word ptr [0100],ax ; OFFSET error

; if sign_x == 1 x += 1 else x -= 1
mov ax,[0100] ; OFFSET sign_x
cmp ax,1
jmp near 0100 ; CJMP jne dec_x
; x += 1
inc word ptr [0100] ; OFFSET x
jmp near 0100 ; OFFSET dec_x_end

; #dec_x
; x -= 1
dec word ptr [0100] ; OFFSET x
; #dec_x_end

; if distance > delta_x goto dec_y_end
mov ax,[0100] ; OFFSET distance
mov bx,[0100] ; OFFSET delta_x
cmp ax,bx
jmp near 0100 ; CJMP jg dec_y_end

; if y == y1 break
mov ax,[0100] ; OFFSET y
mov bx,[0100] ; OFFSET y1
cmp ax,bx
jmp near 0100 ; CJMP je while_true_end

; error = error + delta_x
mov ax,[0100] ; OFFSET delta_x
add word ptr [0100],ax ; OFFSET error

; if sign_y == 1 y += 1 else y -= 1
mov ax,[0100] ; OFFSET sign_y
cmp ax,1
jmp near 0100 ; CJMP jne dec_y
; y += 1
inc word ptr [0100] ; OFFSET y
jmp near 0100 ; OFFSET dec_y_end

; #dec_y
; y -= 1
dec word ptr [0100] ; OFFSET y
; #dec_y_end

; goto while_true
jmp near 0100 ; OFFSET while_true

; #while_true_end

ret
; endp
; #proc_draw_line_end

; #start

; set video mode 13
; graphic mode 320x200
mov ah,00
mov al,13
int 10

; set color
mov al,[0100] ; OFFSET green
mov byte ptr [0100],al ; OFFSET color

; x0 = 10
mov word ptr [0100],000a ; OFFSET x0
; y0 = 10
mov word ptr [0100],000a ; OFFSET y0
; x1 = 310
mov word ptr [0100],0136 ; OFFSET x1
; y1 = 190
mov word ptr [0100],00be ; OFFSET y1

call near 0100 ; OFFSET proc_draw_line

; x0 = 10
mov word ptr [0100],000a ; OFFSET x0
; y0 = 190
mov word ptr [0100],00be ; OFFSET y0
; x1 = 310
mov word ptr [0100],0136 ; OFFSET x1
; y1 = 10
mov word ptr [0100],000a ; OFFSET y1

call near 0100 ; OFFSET proc_draw_line

; x0 = 110
mov word ptr [0100],006e ; OFFSET x0
; y0 = 10
mov word ptr [0100],000a ; OFFSET y0
; x1 = 210
mov word ptr [0100],00d2 ; OFFSET x1
; y1 = 190
mov word ptr [0100],00be ; OFFSET y1

call near 0100 ; OFFSET proc_draw_line

; x0 = 110
mov word ptr [0100],006e ; OFFSET x0
; y0 = 190
mov word ptr [0100],00be ; OFFSET y0
; x1 = 210
mov word ptr [0100],00d2 ; OFFSET x1
; y1 = 10
mov word ptr [0100],000a ; OFFSET y1

call near 0100 ; OFFSET proc_draw_line

; wait for a key press
mov ah,00
int 16

; restore video mode 03
; text mode
mov ah,00
mov al,03
int 10

; exit
mov ah,4C
mov al,0
int 21

