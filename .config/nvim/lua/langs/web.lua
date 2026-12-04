-- HTML, templates, CSS, JavaScript and TypeScript.
-- Needs vscode-langservers-extracted.
local two = { indent = 2 }
return {
  parsers = { 'css', 'html', 'htmldjango', 'javascript', 'jinja', 'tsx', 'typescript' },
  lsp = { 'html', 'cssls' },
  filetypes = {
    html = two,
    htmldjango = two,
    jinja = two,
    css = two,
    javascript = two,
    javascriptreact = two,
    typescript = two,
    typescriptreact = two,
  },
}
