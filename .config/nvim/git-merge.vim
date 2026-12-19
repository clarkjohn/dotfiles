" Merge-focused Neovim setup for `git mergetool`.

set diffopt+=algorithm:histogram,indent-heuristic
set nowrap
set number

function! s:configure_merge_windows() abort
  let l:merged = fnamemodify($MERGED, ':p')

  for l:win in range(1, winnr('$'))
    execute l:win . 'wincmd w'
    let l:path = expand('%:p')

    if l:path ==# l:merged
      setlocal modifiable
      setlocal noreadonly
      let b:merge_target = 1
    else
      setlocal nomodifiable
      setlocal readonly
      unlet! b:merge_target
    endif
  endfor

  for l:win in range(1, winnr('$'))
    execute l:win . 'wincmd w'
    if expand('%:p') ==# l:merged
      return
    endif
  endfor
endfunction

call s:configure_merge_windows()

nnoremap <silent> <leader>gl :diffget LOCAL<CR>
nnoremap <silent> <leader>gr :diffget REMOTE<CR>
nnoremap <silent> <leader>gs :update<CR>
nnoremap <silent> ]x ]c
nnoremap <silent> [x [c

if exists('b:merge_target')
  echo "merge: <leader>gl local  <leader>gr remote  <leader>gs save  ]x/[x next/prev"
endif
