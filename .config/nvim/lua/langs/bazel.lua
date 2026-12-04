-- Bazel BUILD, WORKSPACE and .bzl files. Needs starpls and buildifier.
return {
  parsers = { 'starlark' },
  lsp = { 'starpls' },
  filetypes = {
    bzl = {
      -- buildifier needs the file's path to tell BUILD files from .bzl files.
      formatter = function(buf) return { 'buildifier', '-path', vim.api.nvim_buf_get_name(buf) } end,
    },
  },
}
