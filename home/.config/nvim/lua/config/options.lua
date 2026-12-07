-- Loaded before lazy.nvim starts. LazyVim's own options apply first; only
-- deltas belong here.

-- Format on demand (<leader>cf), never on save. Every formatter rewrites the
-- whole buffer, so on-save turns a one-line edit to a hand-formatted file into
-- a few hundred lines of churn - nixfmt and stylua do exactly that to this
-- repo. <leader>uf / <leader>uF toggle it back on per buffer or globally.
vim.g.autoformat = false

-- LazyVim turns clipboard sync off when SSH_CONNECTION is set, and herdr panes
-- inherit it from the shell that started the server, so yanks never left nvim.
-- Copy over OSC 52. Paste from nvim's own register: herdr never answers OSC 52
-- reads, so which-key's `"` preview would hang 10 s per register. Cmd+V pastes
-- the local clipboard.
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
