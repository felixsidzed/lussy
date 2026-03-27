---@meta

export type Operand =
	  { kind: "R", v: number } 
	| { kind: "K", v: number }
	| { kind: "P", v: number }
	| { kind: "L", v: string }
	| { kind: "i", v: number }
	| { kind: "f", v: number }
	| { kind: "s", v: string }

export type LabelDecl = { line: number }
export type ConstDecl = { idx: number, value: string | number, line: number }
export type Instruction = { opcode: number, operands: { Operand }, line: number }

export type Function = {
	name: string,
	params: { string },
	vararg: boolean,
	code: { Instruction },
	labels: { LabelDecl },
	k: { ConstDecl },
	line: number,
}

export type Chunk = { Function } 

export type TokenKind = "IDENTF" | "INT" | "FLOAT" | "STRING" | "COMMA" | "LPAREN" | "RPAREN" | "ELLIPSIS" | "EQ" | "COLON" | "NEWLINE" | "EOF"
export type Token = { kind: TokenKind, val: string, line: number }
