--!strict
--!optimize 2

local opcodelist = require("./opcodelist")

return function(tokens: { Token }): Chunk
	local pos = 1

	local function cur(): Token return tokens[pos] end
	local function advance(): Token local t = tokens[pos]; pos += 1; return t end

	local function err(msg: string): never
		local t = cur()
		error(string.format("parse error at line %d: %s (got %q)", t.line, msg, t.val), 2)
	end

	local function skipnl()
		while cur().kind == "NEWLINE" do advance() end
	end

	local function expect(k: TokenKind, v: string?): Token
		local t = advance()
		if t.kind ~= k then
			err(string.format("expected %s%s", k, if v then " '"..v.."'" else ""))
		end
		if v and t.val ~= v then
			err(string.format("expected '%s'", v))
		end
		return t
	end

	-- Tries to parse one operand token from the current position.
	-- Returns nil if the next token doesn't look like an operand.
	local function tryParseOperand(): Operand?
		local t = cur()

		if t.kind == "STRING" then
			advance()
			return { kind = "s", v = t.val }
		end

		if t.kind == "FLOAT" then
			advance()
			return { kind = "f", v = tonumber(t.val) :: number }
		end

		if t.kind == "INT" then
			advance()
			return { kind = "i", v = tonumber(t.val) :: number }
		end

		if t.kind == "IDENTF" then
			local val = t.val

			local rn: any = val:match("^R(%d+)$")
			if rn then advance()
				rn = tonumber(rn)
				assert(rn <= 255, "register index must be 0-255")
				return { kind = "R", v = rn }
			end

			local kn = val:match("^K(%d+)$")
			if kn then advance()
				return { kind = "K", v = tonumber(kn) :: number }
			end

			local pn = val:match("^P(%d+)$")
			if pn then advance()
				return { kind = "P", v = tonumber(pn) :: number }
			end

			if val ~= "end" then
				return { kind = "L", v = t.val }
			end
		end

		return nil
	end

	local function parseOperands(): { Operand }
		local ops: { Operand } = {}
		while true do
			local ck = cur().kind
			if ck == "NEWLINE" or ck == "EOF" then break end

			local op = tryParseOperand()
			if op == nil then break end
			ops[#ops + 1] = op
		end
		return ops
	end

	local function parseConst(lineN: number): ConstDecl
		local kt = expect("IDENTF")
		local idx: number
		local kn = kt.val:upper():match("^K(%d+)$")
		if not kn then err("expected K<n> after 'const'") end
		idx = tonumber(kn) :: number

		expect("EQ")

		local vt = cur()
		local value: string | number
		if vt.kind == "STRING" then
			value = advance().val
		elseif vt.kind == "INT" then
			value = tonumber(advance().val) :: number
		elseif vt.kind == "FLOAT" then
			value = tonumber(advance().val) :: number
		else
			err("expected string or number after '='")
		end

		return { idx = idx, value = value, line = lineN }
	end

	local function parseFunc(): Function
		local t = advance()
		local lineN = t.line

		local nameT = expect("IDENTF")
		local name = nameT.val

		expect("LPAREN")
		local params: { string } = {}
		local vararg = false

		while cur().kind ~= "RPAREN" do
			local ck: TokenKind = cur().kind
			if ck == "ELLIPSIS" then
				advance()
				vararg = true
				if cur().kind ~= "RPAREN" then err("'...' must be last parameter") end
			elseif ck == "IDENTF" then
				params[#params + 1] = advance().val
			elseif ck == "COMMA" then
				advance()
			else
				err("unexpected token in parameter list")
			end
		end
		expect("RPAREN")

		while cur().kind == "NEWLINE" do
			advance()
		end

		local k: { ConstDecl } = {}
		local labels: { LabelDecl} = {}
		local code: { Instruction } = {}

		while true do
			skipnl()
			local tok = cur()

			if tok.kind == "EOF" then
				err("unexpected EOF inside function '"..name.."'")
			end

			if tok.kind == "IDENTF" and tok.val:lower() == "end" then
				advance()
				break
			end

			-- `const` declaration
			if tok.kind == "IDENTF" and tok.val:lower() == "const" then
				advance()
				table.insert(k, parseConst(tok.line))
				if cur().kind == "NEWLINE" then advance() end
			elseif tok.kind == "IDENTF" and tokens[pos + 1] and tokens[pos + 1].kind == "COLON" then
				advance()
				advance()
				table.insert(labels, { line = tok.line })
				if cur().kind == "NEWLINE" then advance() end
			elseif tok.kind == "IDENTF" then
				advance()
				local mnemonic = tok.val:upper()
				local operands = parseOperands()
				table.insert(code, {
					opcode = opcodelist[mnemonic],
					operands = operands,
					line = tok.line
				})
				if cur().kind == "NEWLINE" then advance() end
			else
				err("unexpected token '"..tok.val.."'")
			end
		end

		return {
			name = name,
			params = params,
			vararg = vararg,
			code = code,
			k = k,
			labels = labels,
			line = lineN,
		}
	end

	local funcs: { Function } = {}

	skipnl()
	while cur().kind ~= "EOF" do
		local t = cur()
		if t.kind == "IDENTF" and (t.val:lower() == "function" or t.val:lower() == "main") then
			funcs[#funcs + 1] = parseFunc()
		else
			err("expected 'function' or 'main' at top level")
		end
		skipnl()
	end

	return funcs
end
