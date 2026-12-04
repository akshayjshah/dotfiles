-- Go (replaces vim-go). Needs gopls.

local fzf = require('fzf-lua')
local wk = require('which-key')

local function coverage_highlights()
  vim.api.nvim_set_hl(0, 'GoCoverageCovered', { link = 'DiagnosticOk', default = true })
  vim.api.nvim_set_hl(0, 'GoCoverageUncovered', { link = 'DiagnosticError', default = true })
end
coverage_highlights()
vim.api.nvim_create_autocmd('ColorScheme', {
  group = vim.api.nvim_create_augroup('coverage_colors', { clear = true }),
  callback = coverage_highlights,
})

-- Organize imports, then format: the gopls equivalent of goimports.
local function organize_and_format(client, buf)
  local params = vim.lsp.util.make_range_params(0, client.offset_encoding)
  params.context = { only = { 'source.organizeImports' }, diagnostics = {} }
  local res = client:request_sync('textDocument/codeAction', params, 1000, buf)
  for _, action in ipairs(res and res.result or {}) do
    if action.edit then
      vim.lsp.util.apply_workspace_edit(action.edit, client.offset_encoding)
    end
  end
  vim.lsp.buf.format({ bufnr = buf, id = client.id, async = false, timeout_ms = 1000 })
end

-- Used on save and by <leader>xf, in every buffer gopls attaches to.
local function format(buf)
  local gopls = vim.lsp.get_clients({ bufnr = buf, name = 'gopls' })[1]
  if not gopls then return false end
  organize_and_format(gopls, buf)
end

local go = {}
local go_efm = '%f:%l:%c: %m,%f:%l: %m,%\\s%#%f:%l: %m'

-- Run a go command in the current file's directory. Errors go to the quickfix
-- list (with file names made absolute); success just prints a message.
function go.run(args, title, on_success)
  local dir = vim.fn.expand('%:p:h')
  vim.notify(title .. '…')
  vim.system(args, { cwd = dir, text = true }, vim.schedule_wrap(function(res)
    local out = (res.stdout or '') .. (res.stderr or '')
    local lines = vim.split(out, '\n', { trimempty = true })
    for i, line in ipairs(lines) do
      lines[i] = line:gsub('([^%s:]+%.go):(%d+)', function(f, n)
        if f:sub(1, 1) ~= '/' then f = vim.fs.joinpath(dir, (f:gsub('^%./', ''))) end
        return f .. ':' .. n
      end)
    end
    vim.fn.setqflist({}, ' ', { title = title, lines = lines, efm = go_efm })
    if res.code == 0 then
      vim.cmd('cclose')
      if on_success then on_success() else vim.notify(title .. ': ok') end
    else
      vim.cmd('botright copen')
      vim.cmd('wincmd p')
    end
  end))
end

-- Build the package, or compile its tests if this is a _test.go file.
function go.build()
  if vim.fn.expand('%:t'):match('_test%.go$') then
    go.run({ 'go', 'test', '-c', '-o', '/dev/null', '.' }, 'go test -c')
  else
    go.run({ 'go', 'build', '-o', '/dev/null', '.' }, 'go build')
  end
end

function go.run_in_terminal()
  local dir = vim.fn.expand('%:p:h')
  vim.cmd('botright new')
  vim.fn.jobstart({ 'go', 'run', '.' }, { term = true, cwd = dir })
  vim.cmd('startinsert')
end

function go.alternate()
  local file = vim.fn.expand('%:p')
  local alt = file:match('_test%.go$') and file:gsub('_test%.go$', '.go')
    or file:gsub('%.go$', '_test.go')
  vim.cmd.edit(vim.fn.fnameescape(alt))
end

-- Test the function the cursor is in (Test*, Benchmark*, Example*, Fuzz*).
function go.test_func()
  local lnum = vim.fn.search([[^func \(Test\|Benchmark\|Example\|Fuzz\)\w*(]], 'bcnW')
  if lnum == 0 then return vim.notify('No test function found', vim.log.levels.WARN) end
  local name = vim.fn.getline(lnum):match('^func ([%w_]+)')
  if name:match('^Benchmark') then
    go.run({ 'go', 'test', '-run', '^$', '-bench', '^' .. name .. '$', '.' }, 'go test ' .. name)
  else
    go.run({ 'go', 'test', '-run', '^' .. name .. '$', '.' }, 'go test ' .. name)
  end
end

local cov_ns = vim.api.nvim_create_namespace('go_coverage')

-- Toggle coverage highlighting in the current buffer.
function go.coverage_toggle()
  local buf = vim.api.nvim_get_current_buf()
  if #vim.api.nvim_buf_get_extmarks(buf, cov_ns, 0, -1, { limit = 1 }) > 0 then
    vim.api.nvim_buf_clear_namespace(buf, cov_ns, 0, -1)
    return
  end
  local name = vim.fn.expand('%:t')
  local profile = vim.fn.tempname()
  go.run({ 'go', 'test', '-coverprofile=' .. profile, '.' }, 'go test -cover', function()
    if not vim.uv.fs_stat(profile) then return vim.notify('No coverage profile (no tests?)') end
    for line in io.lines(profile) do
      local file, sl, sc, el, ec, count = line:match('^(.+):(%d+)%.(%d+),(%d+)%.(%d+) %d+ (%d+)$')
      if file and vim.fs.basename(file) == name then
        pcall(vim.api.nvim_buf_set_extmark, buf, cov_ns, sl - 1, sc - 1, {
          end_row = el - 1,
          end_col = ec - 1,
          hl_group = tonumber(count) > 0 and 'GoCoverageCovered' or 'GoCoverageUncovered',
          priority = 200,
          strict = false,
        })
      end
    end
    os.remove(profile)
  end)
end

-- Open the HTML coverage report in the browser.
function go.coverage_browser()
  local profile = vim.fn.tempname()
  go.run({ 'go', 'test', '-coverprofile=' .. profile, '.' }, 'go test -cover', function()
    vim.system({ 'go', 'tool', 'cover', '-html=' .. profile })
  end)
end

local function setup(buf)
  local function lmap(lhs, rhs, desc)
    vim.keymap.set('n', '<localleader>' .. lhs, rhs, { buffer = buf, desc = desc })
  end

  wk.add({
    buffer = buf,
    { '<localleader>b', group = 'build' },
    { '<localleader>f', group = 'files' },
    { '<localleader>g', group = 'definitions' },
    { '<localleader>l', group = 'lint' },
    { '<localleader>r', group = 'refactor' },
    { '<localleader>s', group = 'search' },
    { '<localleader>t', group = 'test' },
  })

  -- Build: b
  lmap('bb', go.build, 'Go: build / compile tests')
  lmap('bg', function() go.run({ 'go', 'generate', '.' }, 'go generate') end, 'Go: generate')
  lmap('br', go.run_in_terminal, 'Go: run')

  -- Files: f
  lmap('fa', go.alternate, 'Go: alternate file')

  -- Definitions: g
  lmap('gb', '<C-t>', 'Go: back from definition')
  lmap('gc', fzf.lsp_incoming_calls, 'Go: callers')
  lmap('gd', '<C-]>', 'Go: definition')
  lmap('gi', vim.lsp.buf.hover, 'Go: describe')
  lmap('gr', fzf.lsp_references, 'Go: references')
  lmap('gs', '<cmd>tags<cr>', 'Go: definition stack')

  -- Refactor: r
  lmap('ri', vim.lsp.buf.code_action, 'Go: code actions (implement interface, …)')
  lmap('rr', vim.lsp.buf.rename, 'Go: rename')

  -- Search: s
  lmap('sd', fzf.lsp_document_symbols, 'Go: declarations in file')
  lmap('sD', fzf.lsp_live_workspace_symbols, 'Go: declarations in workspace')

  -- Testing: t
  lmap('tt', function() go.run({ 'go', 'test', '.' }, 'go test') end, 'Go: test package')
  lmap('tf', go.test_func, 'Go: test function')
  lmap('tc', go.coverage_toggle, 'Go: toggle coverage')
  lmap('tb', go.coverage_browser, 'Go: coverage in browser')

  -- Linting: l (gopls runs vet and staticcheck continuously)
  lmap('ll', fzf.diagnostics_document, 'Go: file diagnostics')
  lmap('lv', fzf.diagnostics_workspace, 'Go: workspace diagnostics')
end

return {
  parsers = { 'go', 'gomod', 'gosum', 'gowork' },
  lsp = {
    gopls = {
      settings = { gopls = { staticcheck = true } },
      -- Keep gopls out of Bazel's bazel-* output symlinks, which hold whole build
      -- trees. gopls can't glob them, so list the ones in this workspace's root.
      before_init = function(_, config)
        local filters = { '-**/node_modules' } -- gopls's default, which this replaces
        if config.root_dir then
          for name, kind in vim.fs.dir(config.root_dir) do
            if kind == 'link' and name:match('^bazel%-') then table.insert(filters, '-' .. name) end
          end
        end
        config.settings.gopls.directoryFilters = filters
      end,
    },
  },
  filetypes = {
    go = {
      indent = 2,
      opts = { expandtab = false, formatoptions = 'rq', list = false },
      format = format,
      setup = setup,
    },
    -- gopls attaches to these too, and has always formatted them on save.
    gomod = { format = format },
    gowork = { format = format },
    gotmpl = { format = format },
  },
}
