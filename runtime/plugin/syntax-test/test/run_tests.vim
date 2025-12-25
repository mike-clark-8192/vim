" run_tests.vim - Test runner for syntax dump functionality
"
" Usage:
"   vim -u NONE -N -c "source run_tests.vim" -c "call RunAllTests()" -c "quit!"

set nomore
set noswapfile
source ../syntaxdump.vim

let s:test_results = []
let s:passed = 0
let s:failed = 0

function! s:Log(msg) abort
  call add(s:test_results, a:msg)
  echom a:msg
endfunction

function! s:Assert(condition, msg) abort
  if a:condition
    let s:passed += 1
    call s:Log('  PASS: ' . a:msg)
    return 1
  else
    let s:failed += 1
    call s:Log('  FAIL: ' . a:msg)
    return 0
  endif
endfunction

" Test 1: Basic JSON syntax dump
function! s:TestJSONSyntax() abort
  call s:Log('Test: JSON Syntax Dump')

  " Create a temp file with JSON content
  let test_content = ['{"key": "value"}']
  let tempfile = tempname() . '.json'
  call writefile(test_content, tempfile)

  " Load and dump syntax
  execute 'edit ' . tempfile
  set filetype=json
  syntax on
  doautocmd Syntax

  let outfile = tempfile . '.syntaxregions'
  call SyntaxDump#DumpRegions(outfile)

  " Read and verify output
  let output = readfile(outfile)

  " Check that we have output
  call s:Assert(len(output) > 0, 'Output file has content')

  " Check that header is present
  call s:Assert(output[0] =~ 'SyntaxDump:', 'Header present')
  call s:Assert(output[1] =~ 'Filetype: json', 'Filetype recorded')

  " Check that syntax tags are in the output
  let content_lines = join(output[4:], "\n")
  call s:Assert(content_lines =~ 'jsonBraces', 'jsonBraces tag present')
  call s:Assert(content_lines =~ 'jsonKeyword\|jsonString', 'JSON content tags present')

  " Cleanup
  call delete(tempfile)
  call delete(outfile)
  bwipe!
endfunction

" Test 2: JSON output format
function! s:TestJSONOutputFormat() abort
  call s:Log('Test: JSON Output Format')

  let test_content = ['{"num": 42}']
  let tempfile = tempname() . '.json'
  call writefile(test_content, tempfile)

  execute 'edit ' . tempfile
  set filetype=json
  syntax on
  doautocmd Syntax

  let outfile = tempfile . '.syntaxjson'
  call SyntaxDump#DumpRegionsJSON(outfile)

  let output = readfile(outfile)
  call s:Assert(len(output) > 0, 'JSON output file has content')

  " Parse JSON
  let parsed = json_decode(output[0])
  call s:Assert(has_key(parsed, 'filename'), 'JSON has filename')
  call s:Assert(has_key(parsed, 'lines'), 'JSON has lines array')
  call s:Assert(parsed.filetype == 'json', 'Correct filetype in JSON')

  " Cleanup
  call delete(tempfile)
  call delete(outfile)
  bwipe!
endfunction

" Test 3: Empty file handling
function! s:TestEmptyFile() abort
  call s:Log('Test: Empty File Handling')

  let tempfile = tempname() . '.txt'
  call writefile([], tempfile)

  execute 'edit ' . tempfile
  set filetype=text
  syntax on

  let outfile = tempfile . '.syntaxregions'
  call SyntaxDump#DumpRegions(outfile)

  let output = readfile(outfile)
  call s:Assert(len(output) >= 4, 'Header present even for empty file')

  " Cleanup
  call delete(tempfile)
  call delete(outfile)
  bwipe!
endfunction

" Test 4: XML escaping
function! s:TestXMLEscaping() abort
  call s:Log('Test: XML Character Escaping')

  let test_content = ['<tag>&amp;</tag>']
  let tempfile = tempname() . '.txt'
  call writefile(test_content, tempfile)

  execute 'edit ' . tempfile
  set filetype=text
  syntax on

  let outfile = tempfile . '.syntaxregions'
  call SyntaxDump#DumpRegions(outfile)

  let output = readfile(outfile)
  let content = join(output, "\n")

  call s:Assert(content =~ '&lt;', '< is escaped')
  call s:Assert(content =~ '&gt;', '> is escaped')
  call s:Assert(content =~ '&amp;', '& is escaped')

  " Cleanup
  call delete(tempfile)
  call delete(outfile)
  bwipe!
endfunction

" Run all tests
function! RunAllTests() abort
  call s:Log('========================================')
  call s:Log('Syntax Dump Test Suite')
  call s:Log('========================================')

  call s:TestJSONSyntax()
  call s:TestJSONOutputFormat()
  call s:TestEmptyFile()
  call s:TestXMLEscaping()

  call s:Log('========================================')
  call s:Log('Results: ' . s:passed . ' passed, ' . s:failed . ' failed')
  call s:Log('========================================')

  " Write results to file
  call writefile(s:test_results, 'test_results.txt')

  if s:failed > 0
    cquit!
  endif
endfunction
