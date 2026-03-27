--!strict

local fs = (require)("@lune/fs")
local lexer = require("./lexer")
local parser = require("./parser")
local process = (require)("@lune/process")

assert(process.args[1], "no input file")
local src = fs.readFile(process.args[1])

local toks = lexer(src)
local chunk = parser(toks)

print(chunk[1])
