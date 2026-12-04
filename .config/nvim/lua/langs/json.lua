-- JSON. Needs vscode-langservers-extracted.
return {
  parsers = { 'json' },
  lsp = { 'jsonls' },
  filetypes = {
    json = { indent = 2 },
    jsonc = { indent = 2 },
  },
}
