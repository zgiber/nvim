-- Fix recurring golangci-lint exit code 3 failures in nvim-lint:
-- 1. nvim-lint's built-in golangcilint checks `go env GOMOD` once at load time
--    and runs from Neovim's cwd instead of the buffer's module root.
-- 2. LazyVim triggers nvim-lint on InsertLeave (while unsaved) and on read-only
--    Go stdlib / pkg/mod buffers jumped to via gd.
-- 3. golangci-lint exits with code 3 whenever a package has transient compile
--    errors (already reported inline by gopls).
return {
  {
    "mfussenegger/nvim-lint",
    opts = function(_, opts)
      local lint = require("lint")
      local gcl = lint.linters.golangcilint
      if gcl and type(gcl.args) == "table" and type(gcl.args[#gcl.args]) == "function" then
        -- Always lint the package directory instead of a frozen :p/:h modifier.
        gcl.args[#gcl.args] = function()
          return vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ":h")
        end
      end

      local goroot
      local function get_goroot()
        if goroot == nil then
          local out = vim.fn.system({ "go", "env", "GOROOT" })
          goroot = vim.v.shell_error == 0 and vim.trim(out) or ""
        end
        return goroot
      end

      opts.linters = opts.linters or {}
      opts.linters.golangcilint = vim.tbl_deep_extend("force", opts.linters.golangcilint or {}, {
        ignore_exitcode = true,
        condition = function(ctx)
          if vim.bo.modified or not vim.bo.modifiable or vim.bo.readonly then
            return false
          end
          if ctx.filename == "" or vim.fn.filereadable(ctx.filename) ~= 1 then
            return false
          end
          if ctx.filename:find("/pkg/mod/", 1, true) then
            return false
          end
          local gr = get_goroot()
          if gr ~= "" and vim.startswith(ctx.filename, gr .. "/") then
            return false
          end
          local root = vim.fs.root(ctx.filename, { "go.mod", "go.work" })
          if not root then
            return false
          end
          require("lint").linters.golangcilint.cwd = root
          return true
        end,
      })
    end,
  },
}
