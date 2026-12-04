-- Lua, set up for Neovim config and plugins. Needs lua-language-server.
return {
  parsers = { 'lua' },
  lsp = {
    lua_ls = {
      settings = {
        Lua = {
          runtime = { version = 'LuaJIT' },
          workspace = { checkThirdParty = false, library = { vim.env.VIMRUNTIME } },
        },
      },
    },
  },
  filetypes = {
    lua = { indent = 2 },
  },
}
