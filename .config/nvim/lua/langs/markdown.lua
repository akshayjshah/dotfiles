-- Markdown: hard-wrapped and spell-checked like other prose.
return {
  parsers = { 'markdown', 'markdown_inline' },
  filetypes = {
    markdown = { indent = 2, opts = { textwidth = 79, spell = true } },
  },
}
