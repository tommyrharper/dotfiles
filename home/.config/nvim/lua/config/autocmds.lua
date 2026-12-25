-- avante's own `windows.wrap` default is true, but the sidebar window still
-- comes up with wrap off, so responses scroll sideways.
vim.api.nvim_create_autocmd("FileType", {
  pattern = { "Avante", "AvanteInput", "AvanteSelectedFiles", "AvanteTodos" },
  callback = function(ev)
    vim.schedule(function()
      for _, win in ipairs(vim.fn.win_findbuf(ev.buf)) do
        vim.wo[win].wrap = true
        vim.wo[win].linebreak = true
      end
    end)
  end,
})
