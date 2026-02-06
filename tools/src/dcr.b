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

include "lib\common.bi"
include "lib\dc.bi"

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

