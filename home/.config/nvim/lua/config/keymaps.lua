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

-- zq: the word under the cursor (e.g. just fixed with z=) becomes an Anki spelling card, via ankimcp's spell.py on hetzner.
-- Offline, words wait in `pending` and go with the next zq that reaches hetzner.
local pending = vim.fn.stdpath("state") .. "/anki-spelling.txt"
local function to_anki(word)
  vim.system({ "ssh", "-o", "ConnectTimeout=5", "hetzner", "python3 $(cat ~/.local/share/lifeos/owners/anki)/spell.py", word }, { text = true }, function(r)
    vim.schedule(function()
      if r.code == 255 then -- ssh's own failure: no connection
        vim.fn.writefile({ word }, pending, "a")
        return vim.notify("Anki: offline, " .. word .. " will be sent with the next zq", vim.log.levels.WARN)
      end
      local out = vim.trim(r.code == 0 and r.stdout or r.stderr)
      vim.notify("Anki: " .. out, r.code == 0 and vim.log.levels.INFO or vim.log.levels.ERROR)
      if r.code == 0 and vim.fn.filereadable(pending) == 1 then
        local words = vim.fn.readfile(pending)
        vim.fn.delete(pending)
        vim.iter(words):each(to_anki)
      end
    end)
  end)
end
vim.keymap.set("n", "zq", function()
  local word = vim.fn.expand("<cword>")
  if vim.fn.spellbadword(word:lower())[1] == "" then
    word = word:lower() -- "Separate" at a sentence start, but keeps "Cambridge"
  end
  if not word:match("^%a[%a'-]*$") then
    return vim.notify("Not a word: " .. word, vim.log.levels.WARN)
  end
  vim.notify("Anki: adding " .. word)
  to_anki(word)
end, { desc = "Spelling card to Anki" })
