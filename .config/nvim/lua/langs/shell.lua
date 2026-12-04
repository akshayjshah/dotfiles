-- Shell scripts. Needs bash-language-server, shellcheck and shfmt.
return {
  parsers = { 'bash' },
  lsp = { 'bashls' },
  filetypes = {
    sh = {
      indent = 2,
      formatter = function() return { 'shfmt', '-i', '2', '-s' } end,
    },
    bash = { indent = 2 },
  },
}
