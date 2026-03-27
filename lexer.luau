--!strict
--!optimize 2

return function(s: string): { Token }
	local tokens: { Token } = {}
	local i, line, n = 1, 1, #s

	local function peek(): string return s:sub(i, i) end
	local function advance(): string
		local c = s:sub(i, i)
		i += 1
		if c == "\n" then line += 1 
		end
		return c
	end
	local function pushtok(k: TokenKind, v: string, l: number)
		tokens[#tokens + 1] = { kind = k, val = v, line = l }
	end

	while i <= n do
		local c = peek()

		if c == " " or c == "\t" or c == "\r" then
			advance()

		elseif c == "\n" then
			local l = line
			advance()
			pushtok("NEWLINE", "\n", l)

		elseif c == ";" then
			while i <= n and peek() ~= "\n" do
				advance()
			end

		elseif c == '"' or c == "'" then
			local l, q, buf = line, advance(), ""
			while i <= n and peek() ~= q do
				local ch = advance()
				if ch == "\\" then
					local esc = advance()
					if esc == "n"  then buf ..= "\n"
					elseif esc == "t"  then buf ..= "\t"
					elseif esc == "\\" then buf ..= "\\"
					elseif esc == '"'  then buf ..= '"'
					elseif esc == "'"  then buf ..= "'"
					else buf ..= "\\" .. esc
					end
				else
					buf ..= ch
				end
			end
			advance()
			pushtok("STRING", buf, l)

		elseif c == "." and s:sub(i, i+2) == "..." then
			local l = line
			i += 3
			pushtok("ELLIPSIS", "...", l)

		elseif c == "," then advance(); pushtok("COMMA",  ",", line)
		elseif c == "(" then advance(); pushtok("LPAREN", "(", line)
		elseif c == ")" then advance(); pushtok("RPAREN", ")", line)
		elseif c == "=" then advance(); pushtok("EQ", "=", line)
		elseif c == ":" then advance(); pushtok("COLON",  ":", line)

		elseif c:match("%d") or (c == "-" and s:sub(i+1,i+1):match("%d")) then
			local l = line
			local buf = advance()
			local isFloat = false
			while i <= n and (peek():match("%d") or peek() == "." or peek():lower() == "e") do
				local ch = advance()
				if ch == "." or ch:lower() == "e" then isFloat = true end
				buf ..= ch
			end
			pushtok(if isFloat then "FLOAT" else "INT", buf, l)

		elseif c:match("[%a_]") then
			local l = line
			local buf = ""
			while i <= n and peek():match("[%w_%.@]") do
				buf ..= advance()
			end
			pushtok("IDENTF", buf, l)

		else
			error(`unexpected character {string.format("%q", c)}`)
		end
	end

	pushtok("EOF", "", line)
	return tokens
end
