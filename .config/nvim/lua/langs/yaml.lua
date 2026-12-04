-- YAML. Needs yaml-language-server.
return {
  parsers = { 'yaml' },
  lsp = { 'yamlls' },
  filetypes = {
    yaml = { indent = 2 },
  },
}
