return {
  -- Coverage visualization (pairs with LazyVim's neotest-golang adapter)
  {
    "andythigpen/nvim-coverage",
    dependencies = { "nvim-lua/plenary.nvim" },
    cmd = {
      "Coverage",
      "CoverageLoad",
      "CoverageLoadLcov",
      "CoverageShow",
      "CoverageHide",
      "CoverageToggle",
      "CoverageClear",
      "CoverageSummary",
    },
    keys = {
      { "<leader>tc", "<cmd>Coverage<cr>", desc = "Load & Show Coverage" },
      { "<leader>tC", "<cmd>CoverageSummary<cr>", desc = "Coverage Summary" },
      { "<leader>tL", "<cmd>CoverageLoad<cr>", desc = "Load Coverage" },
    },
    opts = {
      auto_reload = true,
      auto_reload_timeout_ms = 500,
      signs = {
        covered = { hl = "CoverageCovered", text = "▎" },
        uncovered = { hl = "CoverageUncovered", text = "▎" },
        partial = { hl = "CoveragePartial", text = "▎" },
      },
      highlights = {
        covered = { fg = "#98c379", bold = true },
        uncovered = { fg = "#e06c75", bold = true },
        partial = { fg = "#e5c07b", bold = true },
      },
      summary = {
        min_coverage = 80.0,
      },
      lang = {
        go = {
          -- Relative to cwd so it stays in sync when changing cwd in Snacks explorer.
          coverage_file = "coverage.out",
        },
      },
    },
  },

  -- Emit coverage.out from LazyVim's neotest-golang adapter (without legacy neotest-go)
  {
    "nvim-neotest/neotest",
    opts = {
      adapters = {
        ["neotest-golang"] = {
          go_test_args = function()
            return {
              "-v",
              "-race",
              "-count=1",
              "-coverprofile=" .. vim.fn.getcwd() .. "/coverage.out",
            }
          end,
        },
      },
    },
  },
}
