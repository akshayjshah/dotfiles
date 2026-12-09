-- Markdown: hard-wrapped and spell-checked like other prose. Needs rumdl.
return {
  parsers = { 'markdown', 'markdown_inline' },
  lsp = { 'rumdl' },
  filetypes = {
    markdown = {
      indent = 2,
      opts = { textwidth = 79, spell = true },
      -- --silent keeps lint diagnostics out of the formatted output.
      formatter = function() return { 'rumdl', 'fmt', '--silent', '-' } end,
    },
  },
}
