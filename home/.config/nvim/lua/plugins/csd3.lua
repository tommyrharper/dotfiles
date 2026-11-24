-- CSD3 only: tools.nix's binaries over mason's. Mason's prebuilt ones may need
-- a newer glibc than Rocky 8's 2.28 (stylua wants 2.33), and nil would be a
-- cargo build.
if vim.env.DOTFILES_CSD3_INSIDE == nil then
  return {}
end

return {
  { "mason-org/mason.nvim", opts = { PATH = "append" } },
  {
    "neovim/nvim-lspconfig",
    opts = { servers = { nil_ls = { mason = false } } },
  },
}
