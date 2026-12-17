vim.filetype.add({ extension = { templ = "templ" } })

-- Workaround for Neovim 0.12 diagnostic.lua (`underline` at :1845 and `signs`
-- at :1789) crashing with "Index out of bounds" / "Invalid 'line': out of range"
-- when an LSP (notably `templ` proxying longer `*_templ.go` files) publishes
-- diagnostics with `lnum < 0` or `lnum >= line_count`.
if not vim.g._devbox_diagnostic_oob_guarded then
  vim.g._devbox_diagnostic_oob_guarded = true

  local function filter_valid(bufnr, diagnostics)
    if not vim.api.nvim_buf_is_valid(bufnr) or not vim.api.nvim_buf_is_loaded(bufnr) then
      return {}
    end
    local line_count = vim.api.nvim_buf_line_count(bufnr)
    local valid = {}
    for _, d in ipairs(diagnostics) do
      if d.lnum and d.lnum >= 0 and d.lnum < line_count then
        valid[#valid + 1] = d
      end
    end
    return valid
  end

  local function guard_handler(handler)
    local orig_show = handler.show
    local orig_hide = handler.hide
    local pending = {}

    handler.show = function(namespace, bufnr, diagnostics, opts)
      bufnr = bufnr == 0 and vim.api.nvim_get_current_buf() or bufnr
      local key = namespace .. ":" .. bufnr
      if pending[key] then
        pcall(vim.api.nvim_del_autocmd, pending[key])
        pending[key] = nil
      end
      if vim.api.nvim_buf_is_loaded(bufnr) then
        return orig_show(namespace, bufnr, filter_valid(bufnr, diagnostics), opts)
      end
      pending[key] = vim.api.nvim_create_autocmd("BufReadPost", {
        buffer = bufnr,
        once = true,
        callback = function()
          pending[key] = nil
          orig_show(namespace, bufnr, filter_valid(bufnr, diagnostics), opts)
        end,
      })
    end

    handler.hide = function(namespace, bufnr)
      bufnr = bufnr == 0 and vim.api.nvim_get_current_buf() or bufnr
      local key = namespace .. ":" .. bufnr
      if pending[key] then
        pcall(vim.api.nvim_del_autocmd, pending[key])
        pending[key] = nil
      end
      return orig_hide(namespace, bufnr)
    end
  end

  guard_handler(vim.diagnostic.handlers.underline)
  guard_handler(vim.diagnostic.handlers.signs)
end

return {
  {
    "nvim-treesitter/nvim-treesitter",
    opts = function(_, opts)
      vim.list_extend(opts.ensure_installed, { "templ" })
    end,
  },
}
