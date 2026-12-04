-- Git commit messages, rebase todo lists, config and ignore files, and diffs.
return {
  parsers = { 'diff', 'git_config', 'git_rebase', 'gitattributes', 'gitcommit', 'gitignore' },
  filetypes = {
    -- Spelling only: git's ftplugin already wraps commit messages at 72.
    gitcommit = { opts = { spell = true } },
  },
}
