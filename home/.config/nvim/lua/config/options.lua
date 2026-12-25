-- Loaded before lazy.nvim starts. LazyVim's own options apply first; only
-- deltas belong here.

-- Format on demand (<leader>cf), never on save: formatters rewrite the whole buffer, so
-- a one-line edit becomes hundreds of lines of churn. <leader>uf
-- <leader>uF turn it on globally or per buffer.
vim.g.autoformat = false

-- LazyVim turns clipboard sync off over SSH, and herdr panes inherit SSH_CONNECTION.
-- Copy over OSC 52, but paste from nvim's own register: herdr never answers OSC 52
-- reads, so which-key's `"` preview would hang 10 s per register.
if vim.env.SSH_CONNECTION then
  local osc52 = require("vim.ui.clipboard.osc52")
  local function paste()
    return { vim.fn.split(vim.fn.getreg(""), "\n"), vim.fn.getregtype("") }
  end
  vim.g.clipboard = {
    name = "OSC 52 (copy only)",
    copy = { ["+"] = osc52.copy("+"), ["*"] = osc52.copy("*") },
    paste = { ["+"] = paste, ["*"] = paste },
  }
  vim.opt.clipboard = "unnamedplus"
end
