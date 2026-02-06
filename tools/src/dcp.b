' Debug Code Prepare
'
' This script can process a debug.exe raw assembler code to:
' - add the assemble directive "a" at the beginning of the file
' - replace empty lines withe legal empty comment lines ";"
' - add the quit assemble directive "q" at the end of the file

include "lib\common.bi"
include "lib\dc.bi"

sub commonProcessStr(tokens() as string, tokenLastIndex, commentIndex)
	' @todo check instruction grammar

	' get characters
	characters$ = tokens(commentIndex + 2)
	' get characters count
	count = val(tokens(commentIndex + 3))

	' @debug
	' print "characters: " + characters$
	' print "count: " + str$(count)

	tokenLastIndex = 1
	redim tokens(tokenLastIndex) as string

	dataBytes$ = ""

	for i = 1 to count
		dataBytes$ = dataBytes$ + characters$

		if i < count then
			dataBytes$ = dataBytes$ + ","
		end if
	next i

	tokens(0) = "db"
	tokens(1) = dataBytes$
end sub

sub processStr(tokens() as string, tokenLastIndex)
	commentIndex = getCommentsIndex(tokens(), tokenLastIndex)

	' check if there are comments
	if commentIndex <> -1 and commentIndex + 1 <= tokenLastIndex then
		if tokens(commentIndex + 1) = "STR" then
			' this is a string STR instruction

			call commonProcessStr(tokens(), tokenLastIndex, commentIndex)
		end if
	end if
end sub

sub processStrAsciiDollar(tokens() as string, tokenLastIndex)
	commentIndex = getCommentsIndex(tokens(), tokenLastIndex)

	' check if there are comments
	if commentIndex <> -1 and commentIndex + 1 <= tokenLastIndex then
		if tokens(commentIndex + 1) = "STR$" then
			' this is a string STR$ instruction

			call commonProcessStr(tokens(), tokenLastIndex, commentIndex)

			if tokens(1) = "" then
				tokens(1) = chr$(34) + "$" + chr$(34)
			else
				tokens(1) = tokens(1) + "," + chr$(34) + "$" + chr$(34)
			end if
		end if
	end if
end sub

sub processStrAsciiZ(tokens() as string, tokenLastIndex)
	commentIndex = getCommentsIndex(tokens(), tokenLastIndex)

	' check if there are comments
	if commentIndex <> -1 and commentIndex + 1 <= tokenLastIndex then
		if tokens(commentIndex + 1) = "STRZ" then
			' this is a string STRZ instruction

			call commonProcessStr(tokens(), tokenLastIndex, commentIndex)

			if tokens(1) = "" then
				tokens(1) = "0"
			else
				tokens(1) = tokens(1) + ",0"
			end if
		end if
	end if
end sub

sub parseSourceFile(sourceFilename$, targetFilename$)
	sourceFileHandle = freefile
	open sourceFilename$ for input as #sourceFileHandle

	' reset read position to first line
	seek #sourceFileHandle, 1

	targetFileHandle = freefile
	open targetFilename$ for output as #targetFileHandle

	' add assemble directive "a"
	print #targetFileHandle, "a"

	line$ = ""
	linesCount = 0
	maxTokensCount = 20

	do while not eof(sourceFileHandle)
		line input #sourceFileHandle, line$
		linesCount = linesCount + 1

		' check if line is empty
		if myLTrim$(line$) = "" then
			' line is empty
			' replace empty lines by comment lines
			print #targetFileHandle, ";"
		else
			' line is not empty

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
				' - STR
				' - STR$
				' - STRZ
				call processStr(newTokens(), tokenLastIndex)
				call processStrAsciiDollar(newTokens(), tokenLastIndex)
				call processStrAsciiZ(newTokens(), tokenLastIndex)

				newLine$ = linearizeTokens$(newTokens(), tokenLastIndex)

				print #targetFileHandle, newLine$
			end if
		end if
	loop

	' add enter directive (to quit assembler)
	print #targetFileHandle, ""

	' add quit directive "q"
	print #targetFileHandle, "q"

	close targetFileHandle
	close sourceFileHandle
end sub

sub getUsage(argv() as string, argc, usage$)
	usage$ = ""
	usage$ = usage$ + "usage:" + chr$(10)
	usage$ = usage$ + "qb " + argv(0) + " [source file] [log file] [target file] [program file]" + chr$(10)
	usage$ = usage$ + "" + chr$(10)
	usage$ = usage$ + "example: in this case, 'foo.d1' is the source file, 'foo.log' is the log file, 'foo.d2' is the target file and 'foo.com' is the program file" + chr$(10)
	usage$ = usage$ + "qb " + argv(0) + " foo.d1 foo.log foo.d2 foo.com"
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

