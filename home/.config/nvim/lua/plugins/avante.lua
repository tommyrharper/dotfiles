-- ACP providers ride each CLI's own login (`claude`, `codex login`), so the
-- Claude and ChatGPT subscriptions are billed, not API keys. Not
-- `auth_type = "max"`: that reuses Claude Code's OAuth client from a
-- third-party app. Adapters come from tools.nix. <leader>ap switches to codex.
-- Not used on CSD3. The mega.* deps are disabled by name too, or lazy.nvim
-- drops them from lazy-lock.json there and the checkout goes dirty.
local csd3 = vim.env.DOTFILES_CSD3_INSIDE ~= nil

return {
  {
    "yetone/avante.nvim",
    enabled = not csd3,
    -- Required since avante's command rewrite; LazyVim's ai.avante extra lacks it.
    dependencies = { { "ColinKennedy/mega.cmdparse", dependencies = { "ColinKennedy/mega.logging" } } },
    opts = { provider = "claude-code" },
    keys = {
      { "<leader>at", "<cmd>Avante toggle<CR>", desc = "Toggle Avante" },
      -- The ai.avante extra declares these without `mode`, so lazy.nvim only
      -- creates the load trigger in normal mode and avante's own visual
      -- mappings never exist until something else loads the plugin - asking
      -- about a selection is the main reason to reach for it.
      { "<leader>aa", "<cmd>AvanteAsk<CR>", mode = { "n", "v" }, desc = "Ask Avante" },
      -- using `:` instead of `<cmd>` passes the visual range
      { "<leader>ae", ":AvanteEdit<CR>", mode = { "n", "v" }, desc = "Edit Avante" },
    },
  },
  {
    "folke/which-key.nvim",
    opts = {
      spec = {
        { "<leader>a", group = "ai/avante", icon = { icon = "󰚩 ", color = "green" }, mode = { "n", "x" } },
      },
    },
  },
  { "ColinKennedy/mega.cmdparse", enabled = not csd3 },
  { "ColinKennedy/mega.logging", enabled = not csd3 },
}
