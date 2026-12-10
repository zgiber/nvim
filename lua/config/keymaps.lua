-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here
--
-- local t_opts = { silent = true }
--
-- local keymap = vim.keymap.set
--
-- -- Terminal mode
-- keymap("t", "<esc><esc>", "<C-\\><C-N>", t_opts)
-- keymap("t", "<C-Left>", "<C-\\><C-N><C-w>h", t_opts)
-- keymap("t", "<C-Down>", "<C-\\><C-N><C-w>j", t_opts)
-- keymap("t", "<C-Up>", "<C-\\><C-N><C-w>k", t_opts)
-- keymap("t", "<C-Right>", "<C-\\><C-N><C-w>l", t_opts)
vim.keymap.set("n", "<leader>gb", ":Gitsigns blame_line<CR>", { desc = "Git blame line" })

-- Reload every file-backed buffer from disk and restart the LSP servers. Needed
-- after an external tool edits files: for open buffers gopls trusts the LSP
-- overlay over disk, and for files that were never opened the fs watcher can
-- miss new directories.
vim.api.nvim_create_user_command("Resync", function()
  local cur = vim.api.nvim_get_current_buf()
  local discarded = {}
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if
      vim.api.nvim_buf_is_loaded(buf)
      and vim.bo[buf].buftype == ""
      and vim.api.nvim_buf_get_name(buf) ~= ""
    then
      if vim.bo[buf].modified then
        table.insert(discarded, vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":~:."))
      end
      vim.api.nvim_buf_call(buf, function()
        vim.cmd("silent! edit!")
      end)
    end
  end
  vim.api.nvim_set_current_buf(cur)
  vim.cmd("LspRestart")
  if #discarded > 0 then
    vim.notify(
      "Resync discarded unsaved changes in: " .. table.concat(discarded, ", "),
      vim.log.levels.WARN
    )
  end
end, { desc = "Reload all buffers from disk (discards unsaved) and restart LSP" })

vim.keymap.set("n", "<leader>ce", "<cmd>Resync<cr>", { desc = "Resync buffers + LSP" })

-- Neovide passes Cmd through to Neovim but doesn't map Cmd+V; the terminal handles it everywhere else.
if vim.g.neovide then
  vim.keymap.set({ "n", "v" }, "<D-v>", '"+P', { desc = "Paste from clipboard" })
  vim.keymap.set({ "i", "c" }, "<D-v>", "<C-R>+", { desc = "Paste from clipboard" })
end
