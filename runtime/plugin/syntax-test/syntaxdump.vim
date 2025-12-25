" syntaxdump.vim - Dump syntax highlighting as transition markup
" Part of the LLM-assisted syntax development feature
"
" This plugin provides the DumpSyntaxRegions command which outputs a file's
" contents with XML-like tags marking syntax region transitions. This allows
" LLMs to "see" syntax highlighting without screenshots.
"
" Usage:
"   :DumpSyntaxRegions           - Dump to {filename}.syntaxregions
"   :DumpSyntaxRegions outfile   - Dump to specified file
"   vim +DumpSyntaxRegionsAndExit testfile.json  - Dump and exit (batch mode)

if exists('g:loaded_syntaxdump')
  finish
endif
let g:loaded_syntaxdump = 1

" Helper function to escape XML special characters
function! s:XmlEscape(text) abort
  let result = a:text
  let result = substitute(result, '&', '\&amp;', 'g')
  let result = substitute(result, '<', '\&lt;', 'g')
  let result = substitute(result, '>', '\&gt;', 'g')
  return result
endfunction

" Get the stack of syntax group names at a position
function! s:GetSyntaxStack(lnum, col) abort
  let stack = synstack(a:lnum, a:col)
  let names = []
  for id in stack
    call add(names, synIDattr(id, 'name'))
  endfor
  return names
endfunction

" Compare two stacks and find the common prefix length
function! s:CommonPrefixLen(stack1, stack2) abort
  let len1 = len(a:stack1)
  let len2 = len(a:stack2)
  let minlen = min([len1, len2])
  let i = 0
  while i < minlen
    if a:stack1[i] !=# a:stack2[i]
      break
    endif
    let i += 1
  endwhile
  return i
endfunction

" Main function to dump syntax regions
function! SyntaxDump#DumpRegions(...) abort
  " Determine output file
  let outfile = a:0 > 0 ? a:1 : expand('%') . '.syntaxregions'

  " Make sure syntax is loaded
  if !exists('b:current_syntax')
    echohl WarningMsg
    echom 'No syntax loaded for buffer. Loading based on filetype...'
    echohl None
    syntax on
    filetype detect
    doautocmd Syntax
  endif

  " Ensure multi-line regions are properly detected
  syntax sync fromstart

  let lines = []
  let prev_stack = []
  let total_lines = line('$')

  " Add header with metadata
  call add(lines, '<!-- SyntaxDump: ' . expand('%:t') . ' -->')
  call add(lines, '<!-- Filetype: ' . &filetype . ' -->')
  call add(lines, '<!-- Syntax: ' . get(b:, 'current_syntax', 'none') . ' -->')
  call add(lines, '')

  " Process each line
  for lnum in range(1, total_lines)
    let line_text = getline(lnum)
    let line_len = strlen(line_text)
    let output_line = ''

    if line_len == 0
      " Empty line - check if we need to handle multi-line regions
      " Get stack at a virtual first position to see if regions continue
      " For truly empty lines, just output newline with any continuing regions
      call add(lines, output_line)
    else
      " Process each character in the line
      for col in range(1, line_len)
        let char = line_text[col - 1]
        let curr_stack = s:GetSyntaxStack(lnum, col)

        " Find common prefix between previous and current stacks
        let common_len = s:CommonPrefixLen(prev_stack, curr_stack)

        " Close tags that are no longer in the stack (reverse order)
        for i in range(len(prev_stack) - 1, common_len, -1)
          let output_line .= '</' . prev_stack[i] . '>'
        endfor

        " Open new tags
        for i in range(common_len, len(curr_stack) - 1)
          let output_line .= '<' . curr_stack[i] . '>'
        endfor

        " Add the escaped character
        let output_line .= s:XmlEscape(char)

        let prev_stack = curr_stack
      endfor

      " At end of line, DON'T close tags - check if they continue to next line
      " Peek at next line's first char to see if region continues
      let next_lnum = lnum + 1
      let next_stack = []
      if next_lnum <= total_lines
        let next_line = getline(next_lnum)
        if strlen(next_line) > 0
          let next_stack = s:GetSyntaxStack(next_lnum, 1)
        endif
      endif

      " Close tags that won't continue to next line
      let continue_len = s:CommonPrefixLen(prev_stack, next_stack)
      for i in range(len(prev_stack) - 1, continue_len, -1)
        let output_line .= '</' . prev_stack[i] . '>'
      endfor

      call add(lines, output_line)

      " Keep only the continuing part of the stack for next line
      " Note: list[0:-1] in Vim returns all elements, so handle continue_len=0 specially
      let prev_stack = continue_len > 0 ? prev_stack[0:continue_len - 1] : []
    endif
  endfor

  " Write output file
  call writefile(lines, outfile)
  echom 'Syntax regions dumped to: ' . outfile
  return outfile
endfunction

" Command to dump syntax regions
command! -nargs=? -complete=file DumpSyntaxRegions call SyntaxDump#DumpRegions(<f-args>)

" Command for batch mode - dump and exit
command! -nargs=0 DumpSyntaxRegionsAndExit
      \ call SyntaxDump#DumpRegions() |
      \ quit!

" Alternative format: JSON output for programmatic parsing
function! SyntaxDump#DumpRegionsJSON(...) abort
  let outfile = a:0 > 0 ? a:1 : expand('%') . '.syntaxjson'

  " Make sure syntax is loaded
  if !exists('b:current_syntax')
    syntax on
    filetype detect
    doautocmd Syntax
  endif

  let result = {
        \ 'filename': expand('%:t'),
        \ 'filetype': &filetype,
        \ 'syntax': get(b:, 'current_syntax', 'none'),
        \ 'lines': []
        \ }

  let total_lines = line('$')

  for lnum in range(1, total_lines)
    let line_text = getline(lnum)
    let line_len = strlen(line_text)
    let line_data = {'text': line_text, 'regions': []}

    if line_len > 0
      let prev_stack = []
      let region_start = 1

      for col in range(1, line_len + 1)
        let curr_stack = col <= line_len ? s:GetSyntaxStack(lnum, col) : []

        if curr_stack != prev_stack
          " Record the previous region if it had syntax
          if len(prev_stack) > 0 && region_start < col
            call add(line_data.regions, {
                  \ 'start': region_start,
                  \ 'end': col - 1,
                  \ 'stack': prev_stack
                  \ })
          endif
          let region_start = col
          let prev_stack = curr_stack
        endif
      endfor
    endif

    call add(result.lines, line_data)
  endfor

  " Write JSON output
  call writefile([json_encode(result)], outfile)
  echom 'Syntax regions (JSON) dumped to: ' . outfile
  return outfile
endfunction

command! -nargs=? -complete=file DumpSyntaxRegionsJSON call SyntaxDump#DumpRegionsJSON(<f-args>)
