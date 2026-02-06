; Bresenham line algorithm
;
; This is the algorithm for the special case of the first octant (usable with theta in [-pi/8, 0]).
;
; [Bresenham's line algorithm - Wikipedia](https://en.wikipedia.org/wiki/Bresenham%27s_line_algorithm)
; plotLine(x0, y0, x1, y1)
;     dx = x1 - x0
;     dy = y1 - y0
;     D = 2*dy - dx
;     y = y0
;
;     for x from x0 to x1
;         plot(x, y)
;         if D > 0
;             y = y + 1
;             D = D + (2 * (dy - dx))
;         else
;             D = D + 2*dy
;         end if

jmp near 0100 ; OFFSET start

; #data

include "lib\\draw.h"

; #x0
; x0 = 10
dw 0a
; #y0
; y0 = 10
dw 0a
; #x1
; x1 = 310
dw 0136
; #y1
; y1 = 190
dw be
; #delta_x
dw 0
; #delta_y
dw 0
; #x
dw 0
; #y
dw 0
; #distance
dw 0
; #color
db 0

; #start

; set video mode 13
; graphic mode 320x200
mov ah,00
mov al,13
int 10

; set color
mov al,[0100] ; OFFSET green
mov byte ptr [0100],al ; OFFSET color

; delta_x = x1 - x0
mov ax,[0100] ; OFFSET x1
sub ax,[0100] ; OFFSET x0
mov word ptr [0100],ax ; OFFSET delta_x

; delta_y = y1 - y0
mov ax,[0100] ; OFFSET y1
sub ax,[0100] ; OFFSET y0
mov word ptr [0100],ax ; OFFSET delta_y

; x = x0
mov ax,[0100] ; OFFSET x0
mov word ptr [0100],ax ; OFFSET x

; y = y0
mov ax,[0100] ; OFFSET y0
mov word ptr [0100],ax ; OFFSET y

; distance = 2 * dy - dx
; distance += 2 * delta_y
mov ax,[0100] ; OFFSET delta_y
add word ptr [0100],ax ; OFFSET distance
add word ptr [0100],ax ; OFFSET distance
; distance += -delta_x
mov ax,[0100] ; OFFSET delta_x
sub word ptr [0100],ax ; OFFSET distance

; #while_x_le_x1

; if x > x1 goto while_x_le_x1_end
mov ax,[0100] ; OFFSET x
cmp ax,[0100] ; OFFSET x1
jmp near 0100 ; CJMP jnle while_x_le_x1_end

; draw a pixel
mov ah,0c
mov cx,[0100] ; OFFSET x
mov dx,[0100] ; OFFSET y
mov al,[0100] ; OFFSET color
int 10

; if distance > 0
mov ax,[0100] ; OFFSET distance
cmp ax,0
jmp near 0100 ; CJMP jng inc_x

; y += 1
inc word ptr [0100] ; OFFSET y

; distance -= 2 * delta_x
mov ax,[0100] ; OFFSET delta_x
sub word ptr [0100],ax ; OFFSET distance
sub word ptr [0100],ax ; OFFSET distance

; #inc_x
; x += 1
inc word ptr [0100] ; OFFSET x

; distance += 2 * delta_y
mov ax,[0100] ; OFFSET delta_y
add word ptr [0100],ax ; OFFSET distance
add word ptr [0100],ax ; OFFSET distance

; goto while_x_le_x1
jmp near 0100 ; OFFSET while_x_le_x1

; #while_x_le_x1_end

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

