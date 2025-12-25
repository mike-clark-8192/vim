" Filetype detection for JSON5 multiline files
" Extensions: .json5ml, .json5multi, .jsonl5

au BufRead,BufNewFile *.json5ml,*.json5multi,*.jsonl5 setfiletype json5multiline
