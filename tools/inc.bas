' Include
'
' This script is a standalone script to preprocess include instructions.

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

	' make a copy of the file name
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

sub parseSourceFile(sourceFilename$, targetFilename$)
	sourceFileHandle = freefile
	open sourceFilename$ for input as #sourceFileHandle

	' reset read position to first line
	seek #sourceFileHandle, 1

	targetFileHandle = freefile
	open targetFilename$ for output as #targetFileHandle

	line$ = ""
	linesCount = 0
	marker$ = "include "

	do while not eof(sourceFileHandle)
		line input #sourceFileHandle, line$
		linesCount = linesCount + 1

		' find include directive
		position = instr(1, ltrim$(line$), marker$)

		' check if the directive is the first thing of the line
		if position = 1 then
			' include directive found

			' get the include file name
			includeFilename$ = mid$(line$, len(marker$) + 1)

			' @debug
			' print includeFilename$

			' remove double quotes on the left and on the right
			includeFilename$ = mid$(includeFilename$, 2, len(includeFilename$) - 2)

			' replace \\ with \
			includeFilename$ = strReplace$(includeFilename$, "\\", "\")

			if fileExists(includeFilename$) = 1 then
				includeFileHandle = freefile
				open includeFilename$ for input as #includeFileHandle

				includeLine$ = ""
				includeLinesCount = 0

				do while not eof(includeFileHandle)
					line input #includeFileHandle, includeLine$

					' if the last line is empty, do not write it
					if eof(includeFileHandle) and ltrim$(includeLine$) = "" then
						exit do
					end if

					includeLinesCount = includeLinesCount + 1

					print #targetFileHandle, includeLine$
				loop

				close includeFileHandle
			else
				print "warning: include file '" + includeFilename$ + "' not found"
				print "source file '" + sourceFilename$ + "' line " + str$(linesCount)
			end if
		else
			' include directive not found
			print #targetFileHandle, line$
		end if
	loop

	close targetFileHandle
	close sourceFileHandle
end sub

sub getUsage(argv() as string, argc, usage$)
	usage$ = ""
	usage$ = usage$ + "usage:" + chr$(10)
	usage$ = usage$ + "qb " + argv(0) + " [source file] [target file]" + chr$(10)
	usage$ = usage$ + "" + chr$(10)
	usage$ = usage$ + "example: " + "the source file is 'foo.b' and the target file is 'foo.bas'" + chr$(10)
	usage$ = usage$ + "qb " + argv(0) + " foo.b foo.bas"
end sub

' prepare cli args variables
dim argv(9) as string
argc = 0

call parseCliArgs(argv(), argc)

' check if all parameters have been specified
if argc < 3 then
	print "error: one or more command line parameters are missing"
	print ""

	usage$ = ""
	call getUsage(argv(), argc, usage$)
	print usage$
	print ""

	system
end if

sourceFilename$ = argv(1)
targetFilename$ = argv(2)

' check if the source file exists
if fileExists(sourceFilename$) = 0 then
	print "error: source file '" + sourceFilename$ + "' not found"
	print ""

	usage$ = ""
	call getUsage(argv(), argc, usage$)
	print usage$
	print ""

	system
end if

' check if the target file exists
if fileExists(targetFilename$) = 1 then
	print "error: target file '" + targetFilename$ + "' already exists"
	print ""

	usage$ = ""
	call getUsage(argv(), argc, usage$)
	print usage$
	print ""

	system
end if

call parseSourceFile(sourceFilename$, targetFilename$)

system

