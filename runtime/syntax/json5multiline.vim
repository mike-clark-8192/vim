" Vim syntax file
" Language:    JSON5 with multiple top-level objects (JSONL-like)
" Maintainer:  LLM-Assisted Syntax Development Project
" Last Change: 2024
" Description: Syntax highlighting for files containing multiple JSON5 objects
"              separated by whitespace. Useful for viewing exploded JSONL files.
"
" JSON5 Features supported:
"   - Unquoted keys (identifier-style)
"   - Single-quoted strings
"   - Trailing commas
"   - Single-line comments (//)
"   - Multi-line comments (/* */)
"   - Hexadecimal numbers
"   - Leading/trailing decimal points
"   - Infinity, -Infinity, NaN
"   - Explicit plus sign on numbers

if exists("b:current_syntax")
  finish
endif

" Syntax: Comments (JSON5 allows comments, unlike JSON)
" Multi-line comments need 'extend' to span lines properly
syn region  json5Comment      start="/\*"  end="\*/" contains=json5Todo extend
syn match   json5LineComment  "//.*$" contains=json5Todo
syn keyword json5Todo         TODO FIXME XXX NOTE contained

" Syntax: Punctuation
syn match   json5Noise        /[,:]/
syn match   json5Braces       /[{}\[\]]/

" Syntax: Unquoted keys (identifier-style) - JSON5 feature
" Identifiers: start with letter, $, or _, followed by letters, digits, $, _
syn match   json5UnquotedKey  /\<[_$a-zA-Z][_$a-zA-Z0-9]*\>\ze\s*:/

" Syntax: Quoted keys (double-quoted)
syn match   json5KeywordMatch /"\([^"\\]\|\\.\)*"\s*:/ contains=json5Keyword
syn region  json5Keyword      matchgroup=json5Quote start=/"/ end=/"\ze\s*:/ contained contains=json5Escape

" Syntax: Quoted keys (single-quoted) - JSON5 feature
syn match   json5KeywordMatchSQ /'\([^'\\]\|\\.\)*'\s*:/ contains=json5KeywordSQ
syn region  json5KeywordSQ    matchgroup=json5Quote start=/'/ end=/'\ze\s*:/ contained contains=json5Escape

" Syntax: Double-quoted strings
syn match   json5StringMatch  /"\([^"\\]\|\\.\)*"/ contains=json5String
syn region  json5String       matchgroup=json5Quote start=/"/ skip=/\\\\\|\\"/  end=/"/ contains=json5Escape contained

" Syntax: Single-quoted strings - JSON5 feature
syn match   json5StringMatchSQ /'\([^'\\]\|\\.\)*'/ contains=json5StringSQ
syn region  json5StringSQ     matchgroup=json5Quote start=/'/ skip=/\\\\\|\\'/  end=/'/ contains=json5Escape contained

" Syntax: Escape sequences (same as JavaScript)
syn match   json5Escape       /\\["\\/bfnrt']/ contained
syn match   json5Escape       /\\u\x\{4}/ contained
syn match   json5Escape       /\\x\x\{2}/ contained
syn match   json5Escape       /\\$/ contained

" Syntax: Numbers - JSON5 allows more formats
" Order matters! Later patterns have higher priority at same position.
" Standard numbers with decimal and/or exponent
syn match   json5Number       /[+-]\?\<\d\+\%(\.\d\+\)\?\%([eE][+-]\?\d\+\)\?\>/
" Hexadecimal: 0x1A, +0xFF, -0x10
syn match   json5Number       /[+-]\?\<0[xX]\x\+\>/
" Leading decimal point: .5, +.5, -.5
syn match   json5Number       /[+-]\?\.\d\+\%([eE][+-]\?\d\+\)\?/
" Trailing decimal point: 5., +5., -5. (last for highest priority)
syn match   json5Number       /[+-]\?\<\d\+\.\ze[^0-9eE]/
" Infinity and NaN - JSON5 feature
syn keyword json5Number       Infinity NaN
syn match   json5Number       /[+-]Infinity/

" Syntax: Boolean
syn keyword json5Boolean      true false

" Syntax: Null
syn keyword json5Null         null

" Define the default highlighting
hi def link json5Comment      Comment
hi def link json5LineComment  Comment
hi def link json5Todo         Todo
hi def link json5Noise        Delimiter
hi def link json5Braces       Delimiter
hi def link json5String       String
hi def link json5StringSQ     String
hi def link json5Escape       Special
hi def link json5Number       Number
hi def link json5Boolean      Boolean
hi def link json5Null         Constant
hi def link json5Keyword      Label
hi def link json5KeywordSQ    Label
hi def link json5UnquotedKey  Label
hi def link json5Quote        Quote

" Sync: Ensure multi-line comments are properly detected
" Use ccomment sync for C-style /* */ comments
syn sync ccomment json5Comment

let b:current_syntax = "json5multiline"
