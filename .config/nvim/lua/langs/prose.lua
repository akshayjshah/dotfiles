-- Plain-text formats: hard-wrap and spell-check.
local prose = { opts = { textwidth = 79, spell = true } }
return {
  filetypes = {
    text = prose,
    mail = prose,
    rst = prose,
    asciidoc = prose,
  },
}
