return {
  -- Disable autocomplete documentation popup
  {
    "saghen/blink.cmp",
    opts = {
      completion = {
        documentation = {
          auto_show = false,
        },
      },
    },
  },

  -- Formatter for starlark/bazel files
  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = {
        starlark = { "buildifier" },
        bzl = { "buildifier" },
      },
    },
  },

  -- Disable golangci-lint LSP
  -- Configure staticcheck in gopls to ignore ST1000/ST1003
  -- Disable inlay hints
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        golangci_lint_ls = { enabled = false },
        gopls = {
          settings = {
            gopls = {
              staticcheck = true,
              analyses = {
                ST1000 = false,
                ST1003 = false,
              },
              hints = {
                assignVariableTypes = false,
                compositeLiteralFields = false,
                compositeLiteralTypes = false,
                constantValues = false,
                functionTypeParameters = false,
                parameterNames = false,
                rangeVariableTypes = false,
              },
            },
          },
        },
        starpls = {
          filetypes = { "starlark", "bzl" },
        },
        templ = {},

        -- templ's LSP only proxies gopls, so HTML/Tailwind smarts have to come
        -- from their own servers attached to the templ filetype.
        html = {
          filetypes = { "html", "templ" },
          init_options = {
            -- templ fmt owns formatting; html's would mangle the Go blocks.
            provideFormatter = false,
            embeddedLanguages = { css = true, javascript = true },
            configurationSection = { "html", "css", "javascript" },
          },
        },
        -- lspconfig already ships templ in filetypes + includeLanguages,
        -- and falls back to .git as root for config-less Tailwind v4.
        tailwindcss = {},
      },
    },
  },
}
