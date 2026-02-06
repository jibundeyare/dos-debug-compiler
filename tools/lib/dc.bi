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

