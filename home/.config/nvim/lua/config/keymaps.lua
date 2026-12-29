-- Loaded on VeryLazy, after LazyVim's own keymaps, so anything here wins.

-- Paste over a selection without clobbering the register.
vim.cmd([[ xnoremap <expr> p 'pgv"'.v:register.'y' ]])

-- Markdown has no linter registered, so name one.
vim.keymap.set("n", "<leader>cL", function()
  require("lint").try_lint(vim.bo.filetype == "markdown" and "markdownlint-cli2" or nil)
end, { desc = "Lint buffer" })

-- blink.cmp reads buffer-local vim.b.completion, so the toggle is per buffer.
Snacks.toggle({
  name = "Completion",
  get = function()
    return vim.b.completion ~= false
  end,
  set = function(state)
    vim.b.completion = state
  end,
}):map("<leader>uk")

-- zq: the word under the cursor (e.g. just fixed with z=) becomes an Anki spelling card, via ~/ankimcp/spell.py on hetzner.
vim.keymap.set("n", "zq", function()
  local word = vim.fn.expand("<cword>")
  if vim.fn.spellbadword(word:lower())[1] == "" then
    word = word:lower() -- "Separate" at a sentence start, but keeps "Cambridge"
  end
  if not word:match("^%a[%a'-]*$") then
    return vim.notify("Not a word: " .. word, vim.log.levels.WARN)
  end
  vim.notify("Anki: adding " .. word)
  vim.system({ "ssh", "hetzner", "python3", "ankimcp/spell.py", word }, { text = true }, function(r)
    vim.schedule(function()
      local out = vim.trim(r.code == 0 and r.stdout or r.stderr)
      vim.notify("Anki: " .. out, r.code == 0 and vim.log.levels.INFO or vim.log.levels.ERROR)
    end)
  end)
end, { desc = "Spelling card to Anki" })
