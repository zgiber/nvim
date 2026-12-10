-- Use the repo's custom golangci-lint build (with GlintPay/go-linters plugins
-- such as jrpcnaming) when the project has a .custom-gcl.yml.
-- Mirrors the Makefile's `lint` target, which builds to:
--   ~/.cache/custom-gcl/custom-gcl-<golangci version>-<plugin version>
return {
  "mfussenegger/nvim-lint",
  opts = function(_, opts)
    local lint = require("lint")
    local default_cmd = lint.linters.golangcilint.cmd

    ---@diagnostic disable-next-line: assign-type-mismatch
    lint.linters.golangcilint.cmd = function()
      local cfg = vim.fs.find(".custom-gcl.yml", {
        upward = true,
        path = vim.fs.dirname(vim.api.nvim_buf_get_name(0)),
      })[1]
      if not cfg then
        return default_cmd
      end

      local gcl_version, plugin_version, name, dest
      for line in io.lines(cfg) do
        gcl_version = gcl_version or line:match("^version:%s*['\"]?([^'\"%s]+)")
        plugin_version = plugin_version or line:match("^%s+version:%s*['\"]?([^'\"%s]+)")
        name = name or line:match("^name:%s*['\"]?([^'\"%s]+)")
        dest = dest or line:match("^destination:%s*['\"]?([^'\"%s]+)")
      end

      local candidates = {}
      if gcl_version and plugin_version then
        table.insert(
          candidates,
          vim.fn.expand("~/.cache/custom-gcl/custom-gcl-" .. gcl_version .. "-" .. plugin_version)
        )
      end
      if name then
        table.insert(candidates, vim.fs.normalize(vim.fs.dirname(cfg) .. "/" .. (dest or ".") .. "/" .. name))
      end

      for _, bin in ipairs(candidates) do
        if vim.fn.executable(bin) == 1 then
          return bin
        end
      end

      vim.notify_once("Custom golangci-lint not built yet — run `make lint` once", vim.log.levels.WARN)
      return default_cmd
    end
    return opts
  end,
}
