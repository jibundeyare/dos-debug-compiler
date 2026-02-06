' This library contains useful variables and functions

type RegistersType
	ax as integer
	bx as integer
	cx as integer
	dx as integer
	bp as integer
	si as integer
	di as integer
	flags as integer
	ds as integer
	es as integer
end type

type DtaType
	reserved as string * 21
	fileAttribute as string * 1
	fileTime as integer
	fileDate as integer
	fileSize as long
	fileNameExt as string * 13
end type

sub parseCliArgs(argv() as string, argc)
	' @warning the environment variable name must be uppercase
	args$ = ltrim$(rtrim$(environ$("ARGS")))

	' @debug
	' print "args: " + args$

	argc = 0
	index = 0
	length = 0
	position = 1
	nextPosition = instr(position, args$, " ")

	do while nextPosition <> 0
		length = nextPosition - position
		argv(index) = mid$(args$, position, length)
		argc = argc + 1

		position = nextPosition + 1
		nextPosition = instr(position, args$, " ")
		index = index + 1
	loop

	length = len(args$) - position + 1
	argv(index) = mid$(args$, position, length)
	argc = argc + 1
end sub

function fileExists(filename$)
	fileExists = 1

	dim registers as RegistersType
	dim dta as DtaType

	asm$ = ""

	asm$ = asm$ + chr$(&h55)							' push bp
	asm$ = asm$ + chr$(&h89) + chr$(&he5)				' mov bp,sp
	asm$ = asm$ + chr$(&h50)							' push ax
	asm$ = asm$ + chr$(&h51)							' push cx
	asm$ = asm$ + chr$(&h52)							' push dx

	' ax = 0
	asm$ = asm$ + chr$(&h31) + chr$(&hc0)				' xor ax,ax

	' si = param 2 pointer offset
	asm$ = asm$ + chr$(&h8b) + chr$(&h76) + chr$(&h08)	' mov si,[bp+8]
	' dx = si pointer
	asm$ = asm$ + chr$(&h8b) + chr$(&h14)				' mov dx,[si]

	' interrupt set dta
	asm$ = asm$ + chr$(&hb4) + chr$(&h1a)				' mov ah,1a
	asm$ = asm$ + chr$(&hcd) + chr$(&h21)				' int 21

	' si = param 3 pointer offset
	asm$ = asm$ + chr$(&h8b) + chr$(&h76) + chr$(&h0a)	' mov si,[bp+a]
	' dx = search offset
	asm$ = asm$ + chr$(&h8b) + chr$(&h54) + chr$(&h02)	' mov dx,[si+2]

	' si = attribute pointer offset
	asm$ = asm$ + chr$(&h8b) + chr$(&h76) + chr$(&h0c)	' mov si,[bp+c]
	' cx = si pointer
	asm$ = asm$ + chr$(&h8b) + chr$(&h0c)				' mov cx,[si]

	' interrupt find first matching file
	asm$ = asm$ + chr$(&hb4) + chr$(&h4e)				' mov ah,4e
	asm$ = asm$ + chr$(&hcd) + chr$(&h21)				' int 21

	' si = param 1 pointer offset
	asm$ = asm$ + chr$(&h8b) + chr$(&h76) + chr$(&h06)	' mov si,[bp+6]
	' si pointer = ax
	asm$ = asm$ + chr$(&h89) + chr$(&h04)				' mov [si],ax

	' if no error then goto label.exit
	asm$ = asm$ + chr$(&h73) + chr$(&h09)				' jnc label.exit

	' else get extended error code
	asm$ = asm$ + chr$(&hb4) + chr$(&h59)				' mov ah,59
	asm$ = asm$ + chr$(&hcd) + chr$(&h21)				' int 21

	' si = param 5 pointer offset
	asm$ = asm$ + chr$(&h8b) + chr$(&h76) + chr$(&h0e)	' mov si,[bp+e]
	' si pointer = bh
	asm$ = asm$ + chr$(&h88) + chr$(&h3c)				' mov [si],bh

	' label.exit
	asm$ = asm$ + chr$(&h5a)							' pop dx
	asm$ = asm$ + chr$(&h59)							' pop cx
	asm$ = asm$ + chr$(&h58)							' pop ax
	asm$ = asm$ + chr$(&h5d)							' pop bp
	asm$ = asm$ + chr$(&hca) + chr$(&h0a) + chr$(&h00)	' retf hex(5 * 2)

	' 00 = Normal
	' 02 = Hidden
	' 04 = System
	' 08 = Volume label
	' 16 = Directory
	attribute% = 0

	' 08 = Not found, file/item not found
	errorClass% = 0

	' make a copy of the fila name
	search$ = filename$

	' if file name is longer than 63 bytes, truncate it
	' the real length is 64 byte maximum, but the last byte must be a zero byte
	if len(search$) > 63 then
		search$ = mid$(search$, 1, 63)
	end if

	' ensure last byte is a zero byte
	search$ = search$ + chr$(0)

	def seg = varseg(asm$)
	call absolute(errorClass%, attribute%, search$, dta, registers, sadd(asm$))
	def seg

	if errorClass% <> 0 then
		fileExists = 0
	end if
end function

function strReplace$(subject$, search$, replace$)
	newSubject$ = subject$
	position = instr(1, newSubject$, search$)

	do while position <> 0
		temp$ = mid$(newSubject$, 1, position - 1)
		temp$ = temp$ + replace$
		newSubject$ = temp$ + mid$(newSubject$, position + len(search$))

		position = instr(position + len(replace$), newSubject$, search$)
	loop

	strReplace$ = newSubject$
end function

' @debug
' test strReplace function
' text1$ = "foo bar baz foo bar baz"
' text2$ = "bar"
' text3$ = "lorem"
'
' print text1$
' print strReplace$(text1$, text2$, text3$)
'
' text1$ = "1686:010B mov dx,0100 ; OFFSET CR"
' text2$ = "0100"
' text3$ = "0103"
'
' print text1$
' print strReplace$(text1$, text2$, text3$)

function isBinDigit(char$)
	isBinDigit = 0

	select case ucase$(char$)
		case "0"
			isBinDigit = 1
		case "1"
			isBinDigit = 1
	end select
end function

function isDecDigit(char$)
	isDecDigit = 0

	select case ucase$(char$)
		case "0"
			isDecDigit = 1
		case "1"
			isDecDigit = 1
		case "2"
			isDecDigit = 1
		case "3"
			isDecDigit = 1
		case "4"
			isDecDigit = 1
		case "5"
			isDecDigit = 1
		case "6"
			isDecDigit = 1
		case "7"
			isDecDigit = 1
		case "8"
			isDecDigit = 1
		case "9"
			isDecDigit = 1
	end select
end function

function isHexDigit(char$)
	isHexDigit = 0

	select case ucase$(char$)
		case "0"
			isHexDigit = 1
		case "1"
			isHexDigit = 1
		case "2"
			isHexDigit = 1
		case "3"
			isHexDigit = 1
		case "4"
			isHexDigit = 1
		case "5"
			isHexDigit = 1
		case "6"
			isHexDigit = 1
		case "7"
			isHexDigit = 1
		case "8"
			isHexDigit = 1
		case "9"
			isHexDigit = 1
		case "A"
			isHexDigit = 1
		case "B"
			isHexDigit = 1
		case "C"
			isHexDigit = 1
		case "D"
			isHexDigit = 1
		case "E"
			isHexDigit = 1
		case "F"
			isHexDigit = 1
	end select
end function

function charIsSpace(char$)
	charIsSpace = 0

	select case char$
		case chr$(9)
			' tab
			charIsSpace = 1
		case chr$(10)
			' line feed
			charIsSpace = 1
		case chr$(13)
			' carriage return
			charIsSpace = 1
		case chr$(32)
			' space
			charIsSpace = 1
	end select
end function

function charIsQuote(char$)
	charIsQuote = 0

	select case char$
		case chr$(34)
			' double quote
			charIsQuote = 1
		case chr$(39)
			' single quote
			charIsQuote = 1
	end select
end function

' binary number format: 01b
function strIsBinNumber(text$)
	strIsBinNumber = 1

	if mid$(text$, len(text$), 1) <> "b" then
		strIsBinNumber = 0
		exit function
	end if

	for i = 1 to len(text$) - 1
		char$ = mid$(text$, i, 1)

		if isBinDigit(char$) = 0 then
			strIsBinNumber = 0
			exit function
		end if
	next i
end function

' decimal number format: 0123456789d
function strIsDecNumber(text$)
	strIsDecNumber = 1

	if mid$(text$, len(text$), 1) <> "d" then
		strIsDecNumber = 0
		exit function
	end if

	for i = 1 to len(text$) - 1
		char$ = mid$(text$, i, 1)

		if isDecDigit(char$) = 0 then
			strIsDecNumber = 0
			exit function
		end if
	next i
end function

' hexadecimal number format: 0123456789ABCDEF, ABCDEF0123456789
' the number can start with a letter
function strIsHexNumber(text$)
	strIsHexNumber = 1

	for i = 1 to len(text$)
		char$ = mid$(text$, i, 1)

		if isHexDigit(char$) = 0 then
			strIsHexNumber = 0
			exit function
		end if
	next i
end function

function myLTrim$(text$)
	newText$ = ""

	for i = 1 to len(text$)
		char$ = mid$(text$, i, 1)

		' copy characters only if it's not a space
		if charIsSpace(char$) = 0 then
			newText$ = newText$ + char$
		end if
	next i

	myLTrim$ = newText$
end function

function myRTrim$(text$)
	newText$ = ""

	for i = len(text$) to 1 step -1
		char$ = mid$(text$, i, 1)

		' copy characters only if it's not a space
		if charIsSpace(char$) = 0 then
			newText$ = newText$ + char$
		end if
	next i

	myRTrim$ = newText$
end function

