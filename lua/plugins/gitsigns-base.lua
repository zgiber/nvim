-- Quickly change the diff base, so the signs column *and* the snacks explorer
-- show "what changed since <rev>" instead of "what changed since the index".
--
-- Gitsigns supports this natively (`change_base`). The snacks explorer does not:
-- it always shells out to `git status --porcelain`. So we keep a base rev here,
-- run `git diff --name-status <base>` alongside it, and merge the two result
-- sets before snacks paints the tree.

-- Current base rev shared by gitsigns and the explorer. nil = index (default).
local base = { rev = nil }

-- Per git-root cache of the base diff. Keyed by root (not cwd) so moving the
-- explorer around inside the same repo is free.
---@type table<string, {rev: string, entries: table[], dirty: boolean}>
local diff_cache = {}

-- `git diff --name-status` letters -> porcelain XY pairs snacks understands.
-- Renames are disabled (--no-renames), so R/C never show up.
local XY = { A = "A ", M = " M", T = " M", D = " D", U = "UU" }

local function refresh_explorers()
  local pickers = Snacks.picker.get({ source = "explorer", tab = false })
  for _, picker in ipairs(pickers) do
    if picker and not picker.closed then
      picker.list:set_target()
      vim.schedule(function()
        if picker and not picker.closed then
          picker:find()
        end
      end)
    end
  end
end

-- Mark every explorer git-status cache as stale so the next find() recomputes.
local function invalidate_status()
  for _, state in pairs(require("snacks.explorer.git").state) do
    state.last = 0
  end
end

---@param out string  -z separated `git diff --name-status` output
---@param root string
local function parse_diff(out, root)
  local entries = {}
  local parts = vim.split(out or "", "\0", { plain = true })
  local i = 1
  while i < #parts do
    local status, file = parts[i], parts[i + 1]
    if not status or status == "" or not file or file == "" then
      break
    end
    local xy = XY[status:sub(1, 1)]
    if xy then
      entries[#entries + 1] = { status = xy, file = root .. "/" .. file }
    end
    i = i + 2
  end
  return entries
end

-- Refresh the base diff for `cwd`'s repo if we don't have a current one.
local function fetch_diff(cwd)
  local rev = base.rev
  local root = Snacks.git.get_root(cwd)
  if not root then
    return
  end
  if not rev then
    diff_cache[root] = nil
    return
  end
  local cached = diff_cache[root]
  if cached and cached.rev == rev and not cached.dirty then
    return
  end
  -- Keep the old entries visible while the new ones are computed.
  diff_cache[root] = { rev = rev, entries = cached and cached.rev == rev and cached.entries or {}, dirty = false }

  vim.system(
    { "git", "--no-pager", "--no-optional-locks", "diff", "--name-status", "--no-renames", "-z", rev, "--" },
    { cwd = root, text = true },
    vim.schedule_wrap(function(res)
      local current = diff_cache[root]
      if not current or current.rev ~= rev then
        return -- base changed while we were running
      end
      if res.code ~= 0 then
        diff_cache[root] = nil
        return Snacks.notify.warn("git diff against `" .. rev .. "` failed:\n" .. (res.stderr or ""))
      end
      current.entries = parse_diff(res.stdout, root)
      invalidate_status()
      refresh_explorers()
    end)
  )
end

-- Wrap snacks' explorer git module so the base diff is folded into its results.
-- The guard lives on the snacks module, not here, so re-sourcing this file
-- (`:Lazy reload`) can't stack a second set of wrappers on top of the first.
local function patch_explorer()
  local Git = require("snacks.explorer.git")
  if Git.__diff_base_patched then
    return
  end
  Git.__diff_base_patched = true
  local update, _update, refresh = Git.update, Git._update, Git.refresh

  -- Kick off (or reuse) the base diff whenever snacks refreshes git status.
  Git.update = function(cwd, opts)
    fetch_diff(cwd)
    return update(cwd, opts)
  end

  -- Merge cached base-diff entries into the porcelain results. Working-tree
  -- status wins for files present in both, so staged/untracked markers survive.
  Git._update = function(cwd, results)
    local root = Snacks.git.get_root(cwd)
    local cached = root and diff_cache[root]
    if cached and cached.rev == base.rev and #cached.entries > 0 then
      local seen = {}
      local merged = {}
      for _, s in ipairs(results) do
        seen[s.file] = true
        merged[#merged + 1] = s
      end
      for _, s in ipairs(cached.entries) do
        local in_cwd = s.file == cwd or s.file:find(cwd .. "/", 1, true) == 1
        if in_cwd and not seen[s.file] then
          merged[#merged + 1] = s
        end
      end
      results = merged
    end
    return _update(cwd, results)
  end

  -- Whenever snacks decides git state is stale (index write, file change, `u`),
  -- the base diff is stale too.
  Git.refresh = function(path)
    for root, cached in pairs(diff_cache) do
      if path == root or path:find(root .. "/", 1, true) == 1 then
        cached.dirty = true
      end
    end
    return refresh(path)
  end
end

local function set_base(rev)
  require("gitsigns").change_base(rev, true) -- true = apply to all buffers
  base.rev = rev
  patch_explorer()
  diff_cache = {}
  invalidate_status()
  refresh_explorers()
  vim.notify(
    "diff base: " .. (rev or "index") .. " (gitsigns + explorer)",
    vim.log.levels.INFO,
    { title = "Gitsigns" }
  )
end

-- First existing ref wins; used for the "since I branched off" shortcut.
local function upstream_ref()
  for _, ref in ipairs({ "origin/master", "origin/main", "master", "main" }) do
    if vim.fn.system({ "git", "rev-parse", "--verify", "--quiet", ref }) ~= "" then
      return ref
    end
  end
end

local function merge_base()
  local ref = upstream_ref()
  if not ref then
    return vim.notify("No main/master ref found", vim.log.levels.WARN)
  end
  local out = vim.fn.systemlist({ "git", "merge-base", "HEAD", ref })[1]
  if vim.v.shell_error ~= 0 or not out then
    return vim.notify("git merge-base failed", vim.log.levels.ERROR)
  end
  set_base(out)
end

local function pick_commit()
  Snacks.picker.git_log({
    confirm = function(picker, item)
      picker:close()
      if item and item.commit then
        set_base(item.commit)
      end
    end,
  })
end

local function pick_branch()
  Snacks.picker.git_branches({
    confirm = function(picker, item)
      picker:close()
      if item then
        set_base(item.branch or item.commit)
      end
    end,
  })
end

local function prompt_rev()
  vim.ui.input({ prompt = "Diff base rev: " }, function(rev)
    if rev and rev ~= "" then
      set_base(rev)
    end
  end)
end

return {
  {
    "lewis6991/gitsigns.nvim",
    keys = {
      { "<leader>gBB", pick_commit, desc = "Base: pick commit (log)" },
      { "<leader>gBb", pick_branch, desc = "Base: pick branch" },
      { "<leader>gBe", prompt_rev, desc = "Base: enter rev" },
      { "<leader>gBm", merge_base, desc = "Base: merge-base with main/master" },
      {
        "<leader>gBh",
        function()
          set_base("HEAD")
        end,
        desc = "Base: HEAD",
      },
      {
        "<leader>gB1",
        function()
          set_base("HEAD~1")
        end,
        desc = "Base: HEAD~1",
      },
      {
        "<leader>gBr",
        function()
          set_base(nil)
        end,
        desc = "Base: reset to index",
      },
    },
  },
  {
    "folke/which-key.nvim",
    opts = {
      spec = {
        { "<leader>gB", group = "diff base", icon = "󰦒 " },
      },
    },
  },
}
