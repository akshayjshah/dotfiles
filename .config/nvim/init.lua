-- Built-in vim.pack requires Neovim 0.12+.
-- Depends on external tools: gopls, bash-language-server, lua-language-server,
-- yaml-language-server, vscode-langservers-extracted, starpls, tree-sitter-cli,
-- ripgrep, fd, fzf, buildifier, shellcheck, shfmt, and rumdl.

local map = vim.keymap.set
local augroup = function(name) return vim.api.nvim_create_augroup(name, { clear = true }) end
local autocmd = vim.api.nvim_create_autocmd

vim.g.mapleader = ' '
vim.g.maplocalleader = ','

-- Load filetype plugins early so the FileType autocmds below run after
-- Neovim's ftplugins and can override their indentation settings.
vim.cmd('filetype plugin indent on')

---------------------------------------------------------------------------
-- Plugins
---------------------------------------------------------------------------
autocmd('PackChanged', {
  group = augroup('pack_hooks'),
  callback = function(ev)
    if ev.data.spec.name == 'nvim-treesitter' and ev.data.kind == 'update' then
      if not ev.data.active then vim.cmd.packadd('nvim-treesitter') end
      vim.cmd('TSUpdate')
    end
  end,
})

vim.pack.add({
  'https://github.com/gbprod/nord.nvim',
  'https://github.com/tpope/vim-fugitive',
  'https://github.com/tpope/vim-repeat',
  'https://github.com/tpope/vim-unimpaired',
  'https://github.com/kylechui/nvim-surround',
  'https://github.com/nvim-lualine/lualine.nvim',
  'https://github.com/ibhagwan/fzf-lua',
  { src = 'https://github.com/nvim-treesitter/nvim-treesitter', version = 'main' },
  'https://github.com/neovim/nvim-lspconfig',
  'https://github.com/folke/which-key.nvim',
})

---------------------------------------------------------------------------
-- Options
---------------------------------------------------------------------------
local o = vim.opt

o.background = 'dark'                               -- pick colors for a dark terminal background
o.breakindent = true                                -- soft-wrapped lines keep their indent
o.expandtab = true                                  -- in insert mode, insert spaces instead of tabs
o.fileformats = 'unix'                              -- write out everything as a Unix file
o.formatoptions = 'tcqjn'                           -- see :help fo-table for details
o.ignorecase = true                                 -- case-insensitive search (but see smartcase)
o.inccommand = 'split'                              -- live preview of :s, with off-screen matches in a split
o.linebreak = true                                  -- soft-wrap only at reasonable points
o.list = true                                       -- show invisible characters
o.listchars = { tab = '» ', trail = '·' }           -- show tabs as » and trailing spaces as ·
o.matchtime = 2                                     -- how many tenths of a second to blink
o.mouse = 'a'                                       -- enable the mouse in all modes
o.number = true                                     -- absolute number on the current line...
o.relativenumber = true                             -- ...relative everywhere else
o.scrolloff = 3                                     -- keep 3 lines visible above and below the cursor
o.shiftwidth = 4                                    -- indent by 4 columns with >>, << and autoindent
o.showbreak = '↪'                                   -- mark the start of soft-wrapped continuation lines
o.showmatch = true                                  -- briefly jump to the matching bracket
o.showmode = false                                  -- lualine shows the mode
o.signcolumn = 'yes'                                -- keep diagnostics from shifting text sideways
o.smartcase = true                                  -- case-insensitive search unless pattern has capital
o.softtabstop = 4                                   -- <Tab> and <BS> in insert mode move 4 columns
o.spellfile = vim.fn.expand('~/.en_us.utf-8.add')   -- where zg saves words added to the dictionary
o.spelllang = 'en_us'                               -- spell-check in US English
o.splitright = true                                 -- vertical splits open to the right
o.swapfile = false                                  -- don't write .swp files
o.tabstop = 4                                       -- display tab characters 4 columns wide
o.undofile = true                                   -- persistent undo
o.updatetime = 250                                  -- ms of idle time before CursorHold fires
o.virtualedit = 'block'                             -- in visual-block mode, allow the cursor past line ends
o.whichwrap = 'b,s,<,>,~,h,l,[,]'                   -- let these motions wrap to the previous/next line
-- Skip build output and compiled files in file-name completion.
o.wildignore:append({ '*/dist', '*.o', '*.class', '*.pyc', '*.pyo' })
o.wrap = true                                       -- soft-wrap lines
o.writebackup = false                               -- don't make a backup copy while saving

-- Completion popup: shown automatically for LSP buffers (see LspAttach below).
-- noselect means typing never gets hijacked by the menu.
o.completeopt = { 'menuone', 'noselect', 'popup', 'fuzzy' }

---------------------------------------------------------------------------
-- Colors and statusline
---------------------------------------------------------------------------
require('nord').setup({})
vim.cmd.colorscheme('nord')

require('lualine').setup({
  options = { theme = 'nord' },
  sections = {
    lualine_b = {
      { 'branch', fmt = function(s) return #s > 10 and s:sub(1, 9) .. '…' or s end },
      'diff',
      'diagnostics',
    },
  },
})

---------------------------------------------------------------------------
-- Editing plugins
---------------------------------------------------------------------------
require('nvim-surround').setup({})

-- Spacemacs-style popup listing the next keys after <leader> and other prefixes.
local wk = require('which-key')
wk.setup({
  icons = { mappings = false }, -- no icons beside labels; key glyphs stay
})
wk.add({
  { '<leader>b', group = 'buffers' },
  { '<leader>f', group = 'files' },
  { '<leader>fy', group = 'yank path' },
  { '<leader>g', group = 'git' },
  { '<leader>h', group = 'help' },
  { '<leader>q', group = 'quit' },
  { '<leader>r', group = 'repo' },
  { '<leader>s', group = 'search/select' },
  { '<leader>t', group = 'toggles' },
  { '<leader>x', group = 'text' },
})

local fzf = require('fzf-lua')
fzf.setup({
  -- Jump to an existing window if the buffer is already open.
  buffers = { actions = { ['enter'] = fzf.actions.buf_switch_or_edit } },
  git = {
    commits = {
      actions = {
        -- Show the commit in fugitive; checking it out moves to ctrl-o.
        ['enter'] = function(selected)
          local hash = (selected[1] or ''):gsub('\27%[[%d;]*m', ''):match('^%s*(%x+)')
          if hash then vim.cmd.Gedit(hash) end
        end,
        ['ctrl-o'] = fzf.actions.git_checkout,
      },
    },
  },
})

---------------------------------------------------------------------------
-- Languages: parsers, language servers, indentation, formatters and
-- filetype-specific setup all live in lua/langs/<language>.lua.
---------------------------------------------------------------------------
local langs = require('langs')
langs.setup()

---------------------------------------------------------------------------
-- Tree-sitter
---------------------------------------------------------------------------
if vim.fn.executable('tree-sitter') == 1 then
  require('nvim-treesitter').install(langs.parsers()) -- no-op for installed parsers
else
  vim.schedule(function()
    vim.notify('tree-sitter CLI not found; run `brew install tree-sitter-cli` to install parsers',
      vim.log.levels.WARN)
  end)
end

autocmd('FileType', {
  group = augroup('treesitter_start'),
  callback = function(ev)
    pcall(vim.treesitter.start, ev.buf) -- silently falls back to regex syntax
  end,
})

---------------------------------------------------------------------------
-- LSP
---------------------------------------------------------------------------
-- Which servers run, and their settings, are in lua/langs/.
autocmd('LspAttach', {
  group = augroup('lsp_attach'),
  callback = function(ev)
    local client = assert(vim.lsp.get_client_by_id(ev.data.client_id))
    if client:supports_method('textDocument/completion') then
      vim.lsp.completion.enable(true, client.id, ev.buf, { autotrigger = true })
    end
  end,
})

---------------------------------------------------------------------------
-- DWM-style window layout (a Lua port of the parts of dwm.vim I use)
--
-- One master window on the left, all others stacked on the right.
---------------------------------------------------------------------------
local dwm = {}

local function is_float(win)
  return vim.api.nvim_win_get_config(win or 0).relative ~= ''
end

local function normal_win_count()
  local n = 0
  for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if not is_float(w) then n = n + 1 end
  end
  return n
end

-- Move the current master window to the top (or bottom) of the stack.
function dwm.stack(clockwise)
  vim.cmd('1wincmd w')
  vim.cmd(clockwise and 'wincmd K' or 'wincmd J')
end

function dwm.resize()
  vim.cmd('wincmd =')
end

function dwm.new()
  dwm.stack(true)
  vim.cmd('vert topleft new')
  dwm.resize()
end

-- Make the current window the master; if it already is, promote the top of the stack.
function dwm.focus()
  if is_float() or normal_win_count() == 1 then return end
  if vim.fn.winnr() == 1 then vim.cmd('wincmd w') end
  local cur = vim.fn.winnr()
  dwm.stack(true)
  vim.cmd(cur .. 'wincmd w')
  vim.cmd('wincmd H')
  dwm.resize()
end

function dwm.close()
  if vim.fn.winnr() == 1 then
    vim.cmd('close')
    vim.cmd('wincmd H')
    dwm.resize()
  else
    vim.cmd('close')
  end
end

function dwm.rotate(clockwise)
  if is_float() then return end
  dwm.stack(clockwise)
  vim.cmd(clockwise and 'wincmd W' or 'wincmd w')
  vim.cmd('wincmd H')
  dwm.resize()
end

local function any_diff_window()
  for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.wo[w].diff then return true end
  end
  return false
end

-- Pull new windows into the layout, except diff windows (:Gdiffsplit etc.).
-- Deferred so that commands which set 'diff' after splitting are detected.
autocmd('BufWinEnter', {
  group = augroup('dwm'),
  callback = function()
    if not (vim.bo.buflisted or vim.bo.filetype == 'help') then return end
    local win = vim.api.nvim_get_current_win()
    vim.schedule(function()
      if vim.api.nvim_get_current_win() ~= win then return end
      if is_float() or normal_win_count() == 1 then return end
      if vim.bo.filetype == '' or vim.bo.buftype == 'quickfix' then return end
      if any_diff_window() then return end
      vim.cmd('wincmd K')
      dwm.focus()
      dwm.focus()
    end)
  end,
})

---------------------------------------------------------------------------
-- General autocommands
---------------------------------------------------------------------------
-- Create missing parent directories on write.
autocmd('BufWritePre', {
  group = augroup('mkdir_on_write'),
  callback = function(ev)
    if vim.bo[ev.buf].buftype ~= '' or ev.match:match('^%w+://') then return end
    local dir = vim.fs.dirname(ev.match)
    if vim.fn.isdirectory(dir) == 0 then vim.fn.mkdir(dir, 'p') end
  end,
})

-- Pick up changes made outside Neovim when switching buffers or refocusing.
autocmd({ 'FocusGained', 'BufEnter' }, {
  group = augroup('auto_reload'),
  callback = function()
    if vim.fn.getcmdwintype() == '' then vim.cmd('checktime') end
  end,
})

-- Pipe a buffer through its filetype's formatter command (see lua/langs/).
-- Leaves the buffer alone and returns false plus the tool's error on failure
-- (e.g. a syntax error).
local function pipe_format(buf)
  local cmd = langs.filetype(vim.bo[buf].filetype).formatter(buf)
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local res = vim.system(cmd, { stdin = table.concat(lines, '\n') .. '\n', text = true }):wait()
  if res.code ~= 0 then return false, res.stderr end
  local formatted = vim.split(res.stdout, '\n')
  if formatted[#formatted] == '' then table.remove(formatted) end
  if not vim.deep_equal(lines, formatted) then
    local view = vim.fn.winsaveview()
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, formatted)
    vim.fn.winrestview(view)
  end
  return true
end

-- Format on save with the filetype's formatter command, if the tool is
-- installed, or its in-process formatter (gopls for Go). Leave the buffer
-- alone on errors.
autocmd('BufWritePre', {
  group = augroup('format_on_save'),
  pattern = '*',
  callback = function(ev)
    local lang = langs.filetype(vim.bo[ev.buf].filetype)
    if lang.formatter then
      if vim.fn.executable(lang.formatter(ev.buf)[1]) == 1 then pipe_format(ev.buf) end
    elseif lang.format then
      pcall(lang.format, ev.buf) -- fail silently, like vim-go
    end
  end,
})

---------------------------------------------------------------------------
-- Helper functions
---------------------------------------------------------------------------
local function strip_trailing_whitespace()
  local view = vim.fn.winsaveview()
  vim.cmd([[keeppatterns %s/\s\+$//e]])
  vim.fn.winrestview(view)
end

-- :SudoWrite asks for the sudo password inside Neovim (sudo can't prompt on
-- its own here), then writes the buffer with `sudo tee`.
local function sudo_write()
  local file = vim.fn.expand('%:p')
  if file == '' then return vim.notify('SudoWrite: buffer has no file name', vim.log.levels.ERROR) end
  if vim.system({ 'sudo', '-n', 'true' }):wait().code ~= 0 then
    local pw = vim.fn.inputsecret('[sudo] password: ')
    local ok = vim.system({ 'sudo', '-S', '-p', '', '-v' }, { stdin = pw .. '\n' }):wait().code == 0
    pw = nil
    if not ok then return vim.notify('SudoWrite: incorrect password', vim.log.levels.ERROR) end
  end
  local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  local text = table.concat(lines, '\n') .. ((vim.bo.eol or vim.bo.fixeol) and '\n' or '')
  local res = vim.system({ 'sudo', '-n', 'tee', file }, { stdin = text, stdout = false }):wait()
  if res.code ~= 0 then
    return vim.notify('SudoWrite failed: ' .. (res.stderr or ''), vim.log.levels.ERROR)
  end
  vim.cmd('edit!')
end
vim.api.nvim_create_user_command('SudoWrite', sudo_write, {})

-- Search from the current file's directory.
local function grep_cwd()
  local dir = vim.fn.expand('%:p:h')
  return (vim.bo.buftype == '' and dir ~= '') and dir or vim.fn.getcwd()
end

-- Search from the root of the current file's git repo, else the working directory.
local function grep_repo()
  fzf.live_grep({ cwd = vim.fs.root(grep_cwd(), '.git') or vim.fn.getcwd() })
end

-- Copy the current file's path to the system clipboard. `relative` makes it
-- relative to the git repo root (absolute outside a repo); `line` appends :N.
local function yank_path(opts)
  local file = vim.fn.expand('%:p')
  if file == '' then return vim.notify('Buffer has no file name', vim.log.levels.WARN) end
  local text = file
  if opts.name then
    text = vim.fs.basename(file)
  elseif opts.relative then
    local root = vim.fs.root(file, '.git')
    if root then text = vim.fs.relpath(root, file) or file end
  end
  if opts.line then text = text .. ':' .. vim.fn.line('.') end
  vim.fn.setreg('+', text)
  vim.notify('Yanked ' .. text)
end

-- Format the current buffer with the same tools used on save (see lua/langs/),
-- otherwise any attached language server that can format.
local function format_buffer()
  local buf = vim.api.nvim_get_current_buf()
  local ft = vim.bo[buf].filetype
  local lang = langs.filetype(ft)
  local ok, err
  if lang.formatter then
    local tool = lang.formatter(buf)[1]
    if vim.fn.executable(tool) == 0 then
      return vim.notify(tool .. ' not found; run `brew install ' .. tool .. '`', vim.log.levels.WARN)
    end
    ok, err = pipe_format(buf)
  else
    if lang.format then
      ok, err = pcall(lang.format, buf)
    end
    -- format returns false when it can't run (e.g. its LSP isn't attached yet).
    if lang.format and not (ok and err == false) then
      err = ok and nil or err
    elseif #vim.lsp.get_clients({ bufnr = buf, method = 'textDocument/formatting' }) > 0 then
      ok, err = pcall(vim.lsp.buf.format, { bufnr = buf, async = false, timeout_ms = 2000 })
    else
      local what = ft ~= '' and ft .. ' buffers' or 'this buffer'
      return vim.notify('No formatter for ' .. what, vim.log.levels.WARN)
    end
  end
  if not ok then
    vim.notify('Format failed: ' .. vim.trim(tostring(err or '')), vim.log.levels.ERROR)
  end
end

-- Rename (or move) the current file on disk and keep editing it under the new
-- name. Refuses with unsaved changes, so the file on disk is what moves.
local function rename_file()
  local old = vim.fn.expand('%:p')
  if old == '' or vim.bo.buftype ~= '' then
    return vim.notify('Buffer has no file to rename', vim.log.levels.WARN)
  end
  if vim.bo.modified then
    return vim.notify('Save or revert the buffer before renaming', vim.log.levels.WARN)
  end
  vim.ui.input({ prompt = 'Rename to: ', default = old, completion = 'file' }, function(new)
    if not new or new == '' then return end
    new = vim.fn.fnamemodify(vim.fn.expand(new), ':p')
    if new == old then return end
    if vim.uv.fs_stat(new) then
      return vim.notify(new .. ' already exists', vim.log.levels.ERROR)
    end
    vim.fn.mkdir(vim.fs.dirname(new), 'p')
    if vim.fn.rename(old, new) ~= 0 then
      return vim.notify('Could not rename ' .. old, vim.log.levels.ERROR)
    end
    local buf = vim.api.nvim_get_current_buf()
    vim.api.nvim_buf_set_name(buf, new)
    vim.cmd('edit!') -- re-read under the new name, so filetype and LSP follow
    local stale = vim.fn.bufnr(old)
    if stale ~= -1 and stale ~= buf then vim.api.nvim_buf_delete(stale, { force = true }) end
    vim.notify('Renamed to ' .. new)
  end)
end

-- Delete the current file (to the macOS Trash when `trash` exists, otherwise
-- permanently) and close its buffer, after confirming.
local function delete_file()
  local file = vim.fn.expand('%:p')
  if file == '' or vim.bo.buftype ~= '' or not vim.uv.fs_stat(file) then
    return vim.notify('Buffer has no file on disk', vim.log.levels.WARN)
  end
  local has_trash = vim.fn.executable('trash') == 1
  local how = has_trash and 'Move to Trash' or 'Permanently delete'
  if vim.fn.confirm(how .. ' ' .. file .. '?', '&Yes\n&No', 2) ~= 1 then return end
  local ok, err
  if has_trash then
    local res = vim.system({ 'trash', file }, { text = true }):wait()
    ok, err = res.code == 0, res.stderr
  else
    ok, err = os.remove(file)
  end
  if not ok then
    return vim.notify('Could not delete ' .. file .. ': ' .. (err or ''), vim.log.levels.ERROR)
  end
  vim.api.nvim_buf_delete(0, { force = true })
  vim.notify((has_trash and 'Moved to Trash: ' or 'Deleted ') .. file)
end

-- `gs{motion}`: grep for the text covered by the motion.
function _G.__grep_operator(type)
  local lines = vim.fn.getregion(vim.fn.getpos("'["), vim.fn.getpos("']"),
    { type = type == 'line' and 'V' or 'v' })
  local text = vim.trim(lines[1] or '')
  if text ~= '' then fzf.grep({ search = text, cwd = grep_cwd() }) end
end

-- `<leader>xa{motion}`: add the text covered by the motion to the spellfile,
-- by reselecting it and running Vim's own visual-mode `zg`.
function _G.__spellgood_operator(type)
  local mode = ({ line = 'V', block = '\22' })[type] or 'v'
  vim.cmd('normal! `[' .. mode .. '`]zg')
end

---------------------------------------------------------------------------
-- Keybindings
---------------------------------------------------------------------------
-- Escape insert mode with 'jj'.
map('i', 'jj', '<Esc>')

-- For the love of God, stop F1 from launching help.
map({ 'n', 'v', 'o', 'i' }, '<F1>', '<Esc>')

-- No arrow keys for movement. Vi or death! (Uses vim-unimpaired's [e / ]e.)
map('n', '<Up>', '[e', { remap = true })
map('n', '<Down>', ']e', { remap = true })
map('n', '<Left>', '<<')
map('n', '<Right>', '>>')
map('v', '<Up>', '[egv', { remap = true })
map('v', '<Down>', ']egv', { remap = true })
map('v', '<Left>', '<gv')
map('v', '<Right>', '>gv')

-- Move by visual, not actual, lines (useful with soft-wrapping).
map({ 'n', 'v' }, 'j', 'gj')
map({ 'n', 'v' }, 'k', 'gk')

-- DWM window management.
map('n', '<C-j>', '<C-w>w')
map('n', '<C-k>', '<C-w>W')
map('n', '<C-h>', dwm.focus, { desc = 'DWM: focus' })
map('n', '<C-l>', function() dwm.rotate(true) end, { desc = 'DWM: rotate clockwise' })
map('n', '<C-c>', dwm.new, { desc = 'DWM: new window' })
map('n', '<C-x>', dwm.close, { desc = 'DWM: close window' })

-- Yank and paste operations preceded by <leader> use the system clipboard.
map({ 'n', 'v' }, '<leader>y', '"+y', { desc = 'Yank to clipboard' })
map('n', '<leader>Y', '"+yg_', { desc = 'Yank rest of line to clipboard' })
map({ 'n', 'v' }, '<leader>p', '"+p', { desc = 'Paste from clipboard' })
map({ 'n', 'v' }, '<leader>P', '"+P', { desc = 'Paste before from clipboard' })

-- Sudo, then write.
map('c', 'w!!', 'SudoWrite')

-- Grep for a motion's text, or the visual selection.
map('n', 'gs', function()
  vim.o.operatorfunc = 'v:lua.__grep_operator'
  return 'g@'
end, { expr = true, desc = 'Grep operator' })
map('x', 'gs', function() fzf.grep_visual({ cwd = grep_cwd() }) end, { desc = 'Grep selection' })

---------------------------------------------------------------------------
-- Spacemacs-Style Commands
---------------------------------------------------------------------------
-- Top level
map('n', '<leader><space>', fzf.commands, { desc = 'Search commands' })
map('n', '<leader><tab>', '<C-^>', { desc = 'Alternate buffer' })

-- Buffers: leader-b
map('n', '<leader>ba', '<C-^>', { desc = 'Alternate buffer' })
map('n', '<leader>bb', fzf.buffers, { desc = 'Switch buffer' })
map('n', '<leader>bd', '<cmd>bdelete<cr>', { desc = 'Close buffer' })
map('n', '<leader>bR', '<cmd>edit!<cr>', { desc = 'Revert buffer' })
map('n', '<leader>bY', '<cmd>%yank +<cr>', { desc = 'Yank buffer to clipboard' })
map('n', '<leader>bn', '<cmd>bnext<cr>', { desc = 'Next buffer' })
map('n', '<leader>bp', '<cmd>bprevious<cr>', { desc = 'Previous buffer' })
map('n', '<leader>bm', '<cmd>messages<cr>', { desc = 'Show messages' })

-- Files: leader-f
map('n', '<leader>ff', function() fzf.files({ cwd = grep_cwd() }) end, { desc = 'Find file' })
map('n', '<leader>fF', fzf.files, { desc = 'Find file in cwd' })
map('n', '<leader>fr', fzf.history, { desc = 'Recent files' })
map('n', '<leader>fe', function() fzf.files({ cwd = vim.fn.stdpath('config') }) end,
  { desc = 'Find config file' })
map('n', '<leader>fyy', function() yank_path({}) end, { desc = 'Yank path' })
map('n', '<leader>fyl', function() yank_path({ line = true }) end, { desc = 'Yank path:line' })
map('n', '<leader>fyn', function() yank_path({ name = true }) end, { desc = 'Yank file name' })
map('n', '<leader>fyY', function() yank_path({ relative = true }) end, { desc = 'Yank repo path' })
map('n', '<leader>fyL', function() yank_path({ relative = true, line = true }) end,
  { desc = 'Yank repo path:line' })
map('n', '<leader>fR', rename_file, { desc = 'Rename file' })
map('n', '<leader>fD', delete_file, { desc = 'Delete file' })

-- Git: leader-g
map('n', '<leader>gc', fzf.git_commits, { desc = 'Browse commits' })
map('n', '<leader>gb', '<cmd>Git blame<cr>', { desc = 'Git blame' })
map('n', '<leader>gd', '<cmd>Gdiffsplit<cr>', { desc = 'Git diff' })
map('n', '<leader>gl', fzf.git_bcommits, { desc = 'Browse file commits' })
map('n', '<leader>gs', '<cmd>Git<cr>', { desc = 'Git status' })

-- Help: leader-h
map('n', '<leader>hh', fzf.helptags, { desc = 'Search help' })
map('n', '<leader>hk', fzf.keymaps, { desc = 'Search keymaps' })
map('n', '<leader>hc', fzf.commands, { desc = 'Search commands' })
map('n', '<leader>hn', '<cmd>help news<cr>', { desc = 'Neovim news' })
map('n', '<leader>ho', fzf.nvim_options, { desc = 'Search options' })
map('n', '<leader>hH', fzf.highlights, { desc = 'Search highlights' })

-- Quit: leader-q
map('n', '<leader>ql', '<cmd>lsp restart<cr>', { desc = 'Restart language server' })
map('n', '<leader>qr', '<cmd>restart<cr>', { desc = 'Restart Neovim' })

-- Repo: leader-r
map('n', '<leader>rf', fzf.git_files, { desc = 'Find file' })
map('n', '<leader>rs', grep_repo, { desc = 'Search repo' })

-- Search/Select: leader-s
map('n', '<leader>sd', function() fzf.live_grep({ cwd = grep_cwd() }) end, { desc = 'Search directory' })
map('n', '<leader>ss', fzf.blines, { desc = 'Search buffer' })
map('n', '<leader>sb', fzf.lines, { desc = 'Search open buffers' })
map('n', '<leader>sc', '<cmd>nohlsearch<cr>', { desc = 'Clear highlights' })
map('n', '<leader>sl', fzf.resume, { desc = 'Resume last search' })
map('n', '<leader>sr', grep_repo, { desc = 'Search repo' })
map('n', '<leader>sv', 'V`]', { desc = 'Select just-pasted lines' })

-- Toggles: leader-t
map('n', '<leader>tl', '<cmd>setlocal wrap!<cr>', { desc = 'Toggle wrap' })
map('n', '<leader>tn', function()
  local on = not vim.wo.number
  vim.wo.number, vim.wo.relativenumber = on, on
end, { desc = 'Toggle line numbers' })
map('n', '<leader>tS', '<cmd>setlocal spell!<cr>', { desc = 'Toggle spelling' })
map('n', '<leader>tw', '<cmd>setlocal list!<cr>', { desc = 'Toggle whitespace' })

-- Text: leader-x
map('n', '<leader>xc', 'viw~', { desc = 'Toggle case of word' })
map('n', '<leader>xC', 'viW~', { desc = 'Toggle case of WORD' })
map('n', '<leader>xa', function()
  vim.o.operatorfunc = 'v:lua.__spellgood_operator'
  return 'g@'
end, { expr = true, desc = 'Add to dictionary' })
map('n', '<leader>xaa', 'zg', { desc = 'Add word to dictionary' })
map('x', '<leader>xa', 'zg', { desc = 'Add to dictionary' })
map('n', '<leader>xf', format_buffer, { desc = 'Format buffer' })
map('n', '<leader>xs', 'vip:sort<cr>', { desc = 'Sort lines' })
map('x', '<leader>xs', ':sort<cr>', { desc = 'Sort lines' })
map('n', '<leader>xu', 'vip:sort u<cr>', { desc = 'Sort unique lines' })
map('x', '<leader>xu', ':sort u<cr>', { desc = 'Sort unique lines' })
map('n', '<leader>xw', strip_trailing_whitespace, { desc = 'Strip whitespace' })
