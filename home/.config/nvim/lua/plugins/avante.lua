-- ACP providers use each CLI's own login, so the subscriptions are billed, not API
-- keys. Not `auth_type = "max"`: that reuses Claude Code's OAuth client from a
-- third-party app. Adapters come from tools.nix.
return {
  {
    "yetone/avante.nvim",
    -- Required since avante's command rewrite; LazyVim's ai.avante extra lacks it.
    dependencies = { { "ColinKennedy/mega.cmdparse", dependencies = { "ColinKennedy/mega.logging" } } },
    opts = { provider = "claude-code" },
    keys = {
      { "<leader>at", "<cmd>Avante toggle<CR>", desc = "Toggle Avante" },
      -- The ai.avante extra omits `mode`, so in visual mode these would not exist until
      -- something else loads the plugin.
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
}
