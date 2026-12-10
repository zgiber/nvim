return {
  -- Format SQL with sqlfluff on save.
  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = {
        sql = { "sqlfluff" },
      },
      formatters = {
        sqlfluff = {
          -- Run even without a project config file (default requires one).
          require_cwd = false,
          args = function(_, ctx)
            -- `format` (not `fix`) applies layout only and doesn't exit
            -- non-zero on unfixable lint violations, which conform would
            -- otherwise treat as an error and discard the result.
            local args = { "format", "-" }
            -- sqlfluff needs a dialect; default to postgres unless the
            -- project pins one in a .sqlfluff config.
            if not vim.fs.root(ctx.dirname, ".sqlfluff") then
              table.insert(args, 2, "--dialect=postgres")
            end
            return args
          end,
        },
      },
    },
  },

  -- Postgres language server (postgres-language-server / pgtools).
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        postgres_lsp = {
          -- Attach to standalone SQL files, not just projects that ship a
          -- postgres-language-server.jsonc (default requires a workspace).
          workspace_required = false,
        },
      },
    },
  },
}
