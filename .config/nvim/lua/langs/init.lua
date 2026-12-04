-- Loads every lua/langs/<name>.lua and wires it into Neovim. Adding a language
-- means adding one file there; nothing here or in init.lua needs to change.
--
-- Each file returns a table with any of these fields:
--
--   parsers   = { 'go', 'gomod' },         -- tree-sitter parsers to install
--   lsp       = {                          -- language servers to enable:
--     'bashls',                            --   with nvim-lspconfig's defaults
--     gopls = { settings = {...} },        --   or with vim.lsp.config overrides
--   },
--   filetypes = {                          -- settings applied on FileType
--     go = {
--       indent    = 2,                     -- tabstop, softtabstop and shiftwidth
--       opts      = { expandtab = false }, -- any other buffer- or window-local options
--       formatter = function(buf) return { 'gofmt' } end, -- command: buffer on stdin,
--                                                         -- formatted text on stdout
--       format    = function(buf) end,     -- in-process formatting instead; return
--                                          -- false when it can't run (no LSP yet)
--       setup     = function(buf) end,     -- anything else: keymaps, which-key groups
--     },
--   },
--
-- `formatter` and `format` run on save and with <leader>xf (see init.lua).

local M = {}

local specs = {}  -- { name = 'go', spec = {...} }, sorted by name
local by_ft = {}  -- filetype -> its settings table
local ft_owner = {} -- filetype -> name of the file that configured it

local function load()
  local dir = vim.fs.joinpath(vim.fn.stdpath('config'), 'lua', 'langs')
  local names = {}
  for file, kind in vim.fs.dir(dir) do
    if kind == 'file' and file ~= 'init.lua' and file:match('%.lua$') then
      table.insert(names, (file:gsub('%.lua$', '')))
    end
  end
  table.sort(names)

  for _, name in ipairs(names) do
    local ok, spec = pcall(require, 'langs.' .. name)
    if not ok then
      vim.notify('langs/' .. name .. '.lua: ' .. spec, vim.log.levels.ERROR)
    else
      table.insert(specs, { name = name, spec = spec })
      for ft, settings in pairs(spec.filetypes or {}) do
        if ft_owner[ft] then
          vim.notify(('Filetype %s is configured in both langs/%s.lua and langs/%s.lua; using %s')
            :format(ft, ft_owner[ft], name, name), vim.log.levels.WARN)
        end
        by_ft[ft], ft_owner[ft] = settings, name
      end
    end
  end
end

-- Every tree-sitter parser any language asks for, sorted and deduplicated.
function M.parsers()
  local seen, list = {}, {}
  for _, s in ipairs(specs) do
    for _, p in ipairs(s.spec.parsers or {}) do
      if not seen[p] then seen[p] = true; table.insert(list, p) end
    end
  end
  table.sort(list)
  return list
end

-- The settings for a filetype, or an empty table.
function M.filetype(ft)
  return by_ft[ft] or {}
end

function M.setup()
  load()
  vim.g.ts_parsers = M.parsers() -- so `make setup` can install and wait for them

  local servers = {}
  for _, s in ipairs(specs) do
    for k, v in pairs(s.spec.lsp or {}) do
      if type(k) == 'number' then
        table.insert(servers, v)
      else
        vim.lsp.config(k, v)
        table.insert(servers, k)
      end
    end
  end
  vim.lsp.enable(servers)

  vim.api.nvim_create_autocmd('FileType', {
    group = vim.api.nvim_create_augroup('langs', { clear = true }),
    pattern = vim.tbl_keys(by_ft),
    callback = function(ev)
      local settings = by_ft[ev.match]
      if settings.indent then
        local n = settings.indent
        vim.opt_local.tabstop, vim.opt_local.softtabstop, vim.opt_local.shiftwidth = n, n, n
      end
      for name, value in pairs(settings.opts or {}) do
        vim.opt_local[name] = value
      end
      if settings.setup then settings.setup(ev.buf) end
    end,
  })
end

return M
