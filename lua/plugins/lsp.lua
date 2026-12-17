return {
  -- Silence "No information available" when multiple LSPs (e.g. templ + html + tailwindcss) answer hover
  {
    "folke/noice.nvim",
    opts = {
      lsp = {
        hover = {
          silent = true,
        },
      },
    },
  },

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
        -- Run templ via `go run` so the LSP always matches the version pinned
        -- in the project's go.mod (avoids Mason version drift).
        templ = {
          mason = false,
          cmd = { "go", "run", "github.com/a-h/templ/cmd/templ", "lsp" },
        },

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
