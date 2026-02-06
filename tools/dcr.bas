' Debug Code Resolve
'
' This script can process a debug.exe log file to find the memory
' addresses of identifiers and replace references to these identifiers
' by the memory addresses.
'
' The source code that is parsed needd to follow a very strict syntax.
'
' Example:
'
' ; #example_identifier
' db 'random text','$'
' mov ax,0100 ; OFFSET example_identifier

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
sub countTokens(code$, tokenLastIndex)
	tokenLastIndex = 0
	isInsideToken = 0
	isTokenQuoted = 0

	for i = 1 to len(code$)
		char$ = mid$(code$, i, 1)

		if charIsSpace(char$) = 0 then
			' character is not a space

			isInsideToken = 1

			if charIsQuote(char$) then
				if isTokenQuoted = 0 then
					isTokenQuoted = 1
				else
					isTokenQuoted = 0
				end if
			end if
		else
			' character is a space

			if isTokenQuoted <> 1 then
				' token is not quoted
				' skip this char

				' increment token counter
				if isInsideToken = 1 then
					tokenLastIndex = tokenLastIndex + 1
					isInsideToken = 0
				end if
			end if
		end if

	next i
end sub

sub getTokens(code$, tokens() as string, tokenLastIndex)
	tokenLastIndex = 0
	isInsideToken = 0
	isTokenQuoted = 0

	for i = 1 to len(code$)
		char$ = mid$(code$, i, 1)

		if charIsSpace(char$) = 0 then
			' character is not a space

			isInsideToken = 1
			tokens(tokenLastIndex) = tokens(tokenLastIndex) + char$

			if charIsQuote(char$) then
				if isTokenQuoted = 0 then
					isTokenQuoted = 1
				else
					isTokenQuoted = 0
				end if
			end if
		else
			' character is a space

			if isTokenQuoted <> 1 then
				' token is not quoted
				' skip this char

				' increment token counter
				if isInsideToken = 1 then
					tokenLastIndex = tokenLastIndex + 1
					isInsideToken = 0
				end if
			else
				' token is quoted
				tokens(tokenLastIndex) = tokens(tokenLastIndex) + char$
			end if
		end if

	next i
end sub

sub copyTokens(tokens() as string, newTokens() as string, tokenLastIndex)
	for i = 0 to tokenLastIndex
		newTokens(i) = tokens(i)
	next i
end sub

function linearizeTokens$(tokens() as string, tokenLastIndex)
	line$ = ""

	for i = 0 to tokenLastIndex
		if i = 0 then
			line$ = line$ + tokens(i)
		else
			if tokens(i - 1) = chr$(13) + chr$(10) then
				' don't add a space before the token is previous token was a line feed
				line$ = line$ + tokens(i)
			else
				line$ = line$ + " " + tokens(i)
			end if
		end if
	next i

	linearizeTokens$ = line$
end function

function getCommentsIndex(tokens() as string, tokenLastIndex)
	getCommentsIndex = -1

	for i = 0 to tokenLastIndex
		if tokens(i) = ";" then
			getCommentsIndex = i
		end if
	next i
end function

function getSegment$(line$)
	if len(line$) >= 10 then
		getSegment$ = mid$(line$, 1, 4)
		exit function
	end if

	getSegment$ = ""
end function

function getOffset$(line$)
	if len(line$) >= 10 then
		getOffset$ = mid$(line$, 6, 4)
		exit function
	end if

	getOffset$ = ""
end function

function hasAddress(line$)
	segment$ = getSegment(line$)
	offset$ = getOffset(line$)

	' @debug
	' print segment$
	' print offset$

	if segment$ = "" then
		hasAddress = 0
		exit function
	end if

	' test if segment is all digits
	for i = 1 to len(segment$)
		char$ = mid$(segment$, i, 1)

		if isHexDigit(char$) = 0 then
			hasAddress = 0
			exit function
		end if
	next i

	' test if offset is all digits
	for i = 1 to len(offset$)
		char$ = mid$(offset$, i, 1)

		if isHexDigit(char$) = 0 then
			hasAddress = 0
			exit function
		end if
	next i

	hasAddress = 1
end function

function isLastAddress(line$)
	isLastAddress = 0

	if hasAddress(line$) = 1 and len(rtrim$(line$)) = 9 then
		isLastAddress = 1
	end if
end function

' @debug
' test memory address detection functions
' line$ = "1686:0163 ; #foo"
' if hasAddress(line$) = 1 then
' 	print getSegment(line$)
' 	print getOffset(line$)
' 	print "isLastAddress:", isLastAddress(line$)
' end if
'
' line$ = "1686:0169 "
' if hasAddress(line$) = 1 then
' 	print getSegment(line$)
' 	print getOffset(line$)
' 	print "isLastAddress:", isLastAddress(line$)
' end if

sub getIdentifiers(logFilename$, identifiers() as DictionaryType, identifiersLastIndex)
	logFileHandle = freefile
	open logFilename$ for input as #logFileHandle

	' reset read position to first line
	seek #logFileHandle, 1

	line$ = ""
	linesCount = 0
	identifiersLastIndex = 0

	do while not eof(logFileHandle)
		line input #logFileHandle, line$
		linesCount = linesCount + 1

		if hasAddress(line$) = 1 then
			if isLastAddress(line$) = 0 then
				' find identifiers
				identifierPosition = instr(1, line$, "; #")

				if identifierPosition <> 0 then
					' @debug
					' print line$

					' get identifier
					identifier$ = mid$(line$, identifierPosition + 3)

					identifiers(identifiersLastIndex).id = identifier$
					identifiers(identifiersLastIndex).segment = getSegment$(line$)
					identifiers(identifiersLastIndex).offset = getOffset$(line$)
					identifiersLastIndex = identifiersLastIndex + 1
				end if
			else
				identifiers(identifiersLastIndex).id = "end"
				identifiers(identifiersLastIndex).segment = getSegment$(line$)
				identifiers(identifiersLastIndex).offset = getOffset$(line$)
			end if
		end if
	loop

	close logFileHandle

	' @debug
	' print "linesCount:"; linesCount
	' print "identifiersLastIndex:"; identifiersLastIndex
    '
	' for i = 0 to identifiersLastIndex
	' 	print str$(i)
	' 	print identifiers(i).id
	' 	print identifiers(i).segment
	' 	print identifiers(i).offset
	' 	print ""
	' next i
end sub

sub getIdentifierSegment(identifiers() as DictionaryType, identifiersLastIndex, identifier$, segment$)
	segment$ = ""

	for i = 0 to identifiersLastIndex
		if rtrim$(identifiers(i).id) = identifier$ then
			segment$ = identifiers(i).segment
		end if
	next i
end sub

sub getIdentifierOffset(identifiers() as DictionaryType, identifiersLastIndex, identifier$, offset$)
	offset$ = ""

	for i = 0 to identifiersLastIndex
		if rtrim$(identifiers(i).id) = identifier$ then
			offset$ = identifiers(i).offset
		end if
	next i
end sub

' @debug
' test getIdentifier* functions
' identifier$ = "end"
' segment$ = ""
' offset$ = ""
'
' call getIdentifierSegment(identifiers(), identifiersLastIndex, identifier$, segment$)
' call getIdentifierOffset(identifiers(), identifiersLastIndex, identifier$, offset$)
'
' print identifier$
' print segment$
' print offset$

sub processCjmp(tokens() as string, tokenLastIndex, identifiers() as DictionaryType, identifiersLastIndex)
	commentIndex = getCommentsIndex(tokens(), tokenLastIndex)

	' check if there are comments
	if commentIndex <> -1 and commentIndex + 1 <= tokenLastIndex then
		if tokens(commentIndex + 1) = "CJMP" then
			' this is a conditional jump CJMP instruction

			' @todo check instruction grammar

			' get jump instruction and identifier
			jumpInstruction$ = tokens(commentIndex + 2)
			identifier$ = tokens(commentIndex + 3)

			address$ = ""
			call getIdentifierOffset(identifiers(), identifiersLastIndex, identifier$, address$)

			' @debug
			' print "jumpInstruction: " + jumpInstruction$
			' print "identifier: " + identifier$
			' print "address: " + address$

			tokenLastIndex = 3
			redim tokens(tokenLastIndex) as string

			tokens(0) = jumpInstruction$
			tokens(1) = address$
			tokens(2) = chr$(13) + chr$(10)
			tokens(3) = "nop"
		end if
	end if
end sub

sub processSegment(tokens() as string, tokenLastIndex, identifiers() as DictionaryType, identifiersLastIndex)
	commentIndex = getCommentsIndex(tokens(), tokenLastIndex)

	' check if there are comments
	if commentIndex <> -1 and commentIndex + 1 <= tokenLastIndex then
		if tokens(commentIndex + 1) = "SEGMENT" then
			' this is an SEGMENT instruction

			' @todo check instruction grammar

			' get identifier
			identifier$ = tokens(commentIndex + 2)
			oldAddress$ = "0100"

			' check if a value has been specified after the identifier
			if commentIndex + 3 <= tokenLastIndex then
				' there is a value after the identifier
				' check if it's a hex value
				if strIsHexNumber(tokens(commentIndex + 3)) = 1 then
					' it's a hex value so it's the value to replace
					oldAddress$ = tokens(commentIndex + 3)
				end if
			end if

			newAddress$ = ""
			call getIdentifierSegment(identifiers(), identifiersLastIndex, identifier$, newAddress$)

			' @debug
			' print "identifier: " + identifier$
			' print "oldAddress: " + oldAddress$
			' print "newAddress: " + newAddress$

			for i = 0 to tokenLastIndex
				' stop if we have reached comments
				if tokens(i) = ";" then
					exit for
				end if

				tokens(i) = strReplace(tokens(i), oldAddress$, newAddress$)
			next i
		end if
	end if
end sub

sub processOffset(tokens() as string, tokenLastIndex, identifiers() as DictionaryType, identifiersLastIndex)
	commentIndex = getCommentsIndex(tokens(), tokenLastIndex)

	' check if there are comments
	if commentIndex <> -1 and commentIndex + 1 <= tokenLastIndex then
		if tokens(commentIndex + 1) = "OFFSET" then
			' this is an OFFSET instruction

			' @todo check instruction grammar

			' get identifier
			identifier$ = tokens(commentIndex + 2)
			oldAddress$ = "0100"

			' check if a value has been specified after the identifier
			if commentIndex + 3 <= tokenLastIndex then
				' there is a value after the identifier
				' check if it's a hex value
				if strIsHexNumber(tokens(commentIndex + 3)) = 1 then
					' it's a hex value so it's the value to replace
					oldAddress$ = tokens(commentIndex + 3)
				end if
			end if

			newAddress$ = ""
			call getIdentifierOffset(identifiers(), identifiersLastIndex, identifier$, newAddress$)

			' @debug
			' print "identifier: " + identifier$
			' print "oldAddress: " + oldAddress$
			' print "newAddress: " + newAddress$

			for i = 0 to tokenLastIndex
				' stop if we have reached comments
				if tokens(i) = ";" then
					exit for
				end if

				tokens(i) = strReplace(tokens(i), oldAddress$, newAddress$)
			next i
		end if
	end if
end sub

sub createTargetFile(sourceFilename$, targetFilename$, programFilename$, identifiers() as DictionaryType, identifiersLastIndex)
	sourceFileHandle = freefile
	open sourceFilename$ for input as #sourceFileHandle

	' reset read position to first line
	seek #sourceFileHandle, 1

	targetFileHandle = freefile
	open targetFilename$ for output as #targetFileHandle

	line$ = ""
	linesCount = 0
	maxTokensCount = 20

	do while not eof(sourceFileHandle)
		line input #sourceFileHandle, line$
		linesCount = linesCount + 1

		if rtrim$(line$) = "" then
			' last line of code reached
			' stop processing
			print #targetFileHandle, line$
			exit do
		end if

		redim tokens(maxTokensCount) as string
		tokenLastIndex = 0

		call countTokens(line$, tokenLastIndex)

		' check the length of the line
		if tokenLastIndex > maxTokensCount then
			' if the line has more than max tokens count
			' treat it as a regular comment line
			' print as is
			print #targetFileHandle, line$
		else
			' the line has less or equal tokens as max tokens count
			' it can be an instruction comment

			call getTokens(line$, tokens(), tokenLastIndex)

			' @debug
			' print "tokenLastIndex:"; tokenLastIndex
			'
			' for i = 0 to tokenLastIndex
			' 	print "token:"; i; tokens(i)
			' next i

			redim newTokens(tokenLastIndex) as string

			call copyTokens(tokens(), newTokens(), tokenLastIndex)

			' @debug
			' for i = 0 to tokenLastIndex
			' 	print "newToken:"; i; newTokens(i)
			' next i

			' process all instructions:
			' - CJMP
			' - SEGMENT
			' - OFFSET
			call processCjmp(newTokens(), tokenLastIndex, identifiers(), identifiersLastIndex)
			call processSegment(newTokens(), tokenLastIndex, identifiers(), identifiersLastIndex)
			call processOffset(newTokens(), tokenLastIndex, identifiers(), identifiersLastIndex)

			newLine$ = linearizeTokens$(newTokens(), tokenLastIndex)

			print #targetFileHandle, newLine$
		end if
	loop

	' append recording and exit instructions
	identifier$ = "end"
	offset$ = ""
	call getIdentifierOffset(identifiers(), identifiersLastIndex, identifier$, offset$)

	print #targetFileHandle, "n " + programFilename$
	print #targetFileHandle, "r cx"
	print #targetFileHandle, offset$
	print #targetFileHandle, "w"
	print #targetFileHandle, "q"
	print #targetFileHandle, ""

	close targetFileHandle

	close sourceFileHandle

	' @debug
	' print "linesCount:"; linesCount
	' print "segmentMarkersCount:"; segmentMarkersCount
	' print "offsetMarkersCount:"; offsetMarkersCount
end sub

sub getUsage(argv() as string, argc, usage$)
	usage$ = ""
	usage$ = usage$ + "usage:" + chr$(10)
	usage$ = usage$ + "qb " + argv(0) + " [source file] [log file] [target file] [program file]" + chr$(10)
	usage$ = usage$ + "" + chr$(10)
	usage$ = usage$ + "example: in this case, 'foo.asm' is the source file, 'debug.log' is the log file, 'debug.asm' is the target file and 'foo.com' is the final program file" + chr$(10)
	usage$ = usage$ + "qb " + argv(0) + " foo.asm debug.log debug.asm foo.com"
end sub

' prepare cli args variables
dim argv(9) as string
argc = 0

call parseCliArgs(argv(), argc)

' @debug
' test parseCliArgs function
' print "argc:"; argc
' print "args:"
' for i = 0 to argc - 1
' 	print i; argv(i)
' next i

' check if all parameters have been specified
if argc < 5 then
	print "error: one or more command line parameters are missing"
	print ""

	usage$ = ""
	call getUsage(argv(), argc, usage$)
	print usage$
	print ""

	system
end if

sourceFilename$ = argv(1)
logFilename$ = argv(2)
targetFilename$ = argv(3)
programFilename$ = argv(4)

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

' check if the log file exists
if fileExists(logFilename$) = 0 then
	print "error: log file '" + logFilename$ + "' not found"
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

' check if the program file exists
if fileExists(programFilename$) = 1 then
	print "error: program file '" + programFilename$ + "' already exists"
	print ""

	usage$ = ""
	call getUsage(argv(), argc, usage$)
	print usage$
	print ""

	system
end if

' create dictionnary type
type DictionaryType
	id as string * 80
	segment as string * 4
	offset as string * 4
end type

dim identifiers(99) as DictionaryType
identifiersLastIndex = 0

call getIdentifiers(logFilename$, identifiers(), identifiersLastIndex)

' @debug
' print "linesCount:"; linesCount
' print "identifiersLastIndex:"; identifiersLastIndex
'
' for i = 0 to identifiersLastIndex
' 	print str$(i)
' 	print identifiers(i).id
' 	print identifiers(i).segment
' 	print identifiers(i).offset
' 	print ""
' next i

call createTargetFile(sourceFilename$, targetFilename$, programFilename$, identifiers(), identifiersLastIndex)

' @debug
' wait for a key press
' print "press a key"
' print ""
' while inkey$ = ""
' wend

' @debug
' system

system

