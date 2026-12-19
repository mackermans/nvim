-- Plugin updates with a cooldown: only move to commits / releases that have been
-- public for at least `M.days` days, so others can catch a compromised one first.
--
-- Commit dates can be forged, so the age of anything that arrives after the first
-- run is counted from when this machine first saw it. History that was already
-- there on the first run can only be judged by its commit dates.
local M = {}

M.days = 14
M.state_file = vim.fn.stdpath 'state' .. '/lazy-cooldown.json'

---@class CooldownSeen
---@field commit string
---@field time integer when it was first seen, 0 if it was there on the first run

---@class CooldownState
---@field url string
---@field branch string
---@field tips CooldownSeen[] branch tips, oldest first
---@field tags table<string, CooldownSeen>

---@return string? stdout nil if the command failed
local function git(dir, ...)
  local result = vim.system({ 'git', ... }, { cwd = dir, text = true }):wait()
  return result.code == 0 and vim.trim(result.stdout) or nil
end

local function is_ancestor(dir, old, new)
  return git(dir, 'merge-base', '--is-ancestor', old, new) ~= nil
end

---@return table<string, CooldownState>
local function read_state()
  if not vim.uv.fs_stat(M.state_file) then
    return {}
  end
  -- Let errors through: silently starting over would forget what is still cooling down
  return vim.json.decode(table.concat(vim.fn.readfile(M.state_file), '\n'))
end

local function write_state(state)
  local tmp = ('%s.%d'):format(M.state_file, vim.uv.os_getpid())
  vim.fn.mkdir(vim.fs.dirname(M.state_file), 'p')
  vim.fn.writefile({ vim.json.encode(state) }, tmp)
  assert(vim.uv.fs_rename(tmp, M.state_file))
end

local function cutoff()
  return os.time() - M.days * 24 * 60 * 60
end

---@return LazyPlugin[]
local function managed_plugins()
  local plugins = vim.tbl_filter(function(plugin)
    return plugin.url and plugin._.installed and not (plugin._.is_local or plugin.pin or plugin.commit or plugin.tag)
  end, vim.tbl_values(require('lazy.core.config').plugins))
  table.sort(plugins, function(a, b)
    return a.name < b.name
  end)
  return plugins
end

--- Record when the fetched branch tips and tags were first seen
---@return table<string, CooldownState>
function M.observe()
  local Git = require 'lazy.manage.git'
  local state, now = read_state(), os.time()

  for _, plugin in ipairs(managed_plugins()) do
    local branch = Git.get_branch(plugin)
    local tip = branch and Git.get_commit(plugin.dir, branch, true)
    if tip then
      local entry = state[plugin.name]
      local first = not entry or entry.url ~= plugin.url or entry.branch ~= branch
      if first then
        entry = { url = plugin.url, branch = branch, tips = {}, tags = {} }
        state[plugin.name] = entry
      end
      local time = first and 0 or now

      if not entry.tips[#entry.tips] or entry.tips[#entry.tips].commit ~= tip then
        table.insert(entry.tips, { commit = tip, time = time })
      end
      -- Only the newest tip that has cooled down is still of interest
      while entry.tips[2] and entry.tips[2].time <= cutoff() do
        table.remove(entry.tips, 1)
      end

      local tags = {}
      for tag, commit in pairs(Git.get_tag_refs(plugin.dir)) do
        local seen = entry.tags[tag]
        -- A tag that was moved to another commit starts over
        tags[tag] = seen and seen.commit == commit and seen or { commit = commit, time = time }
      end
      entry.tags = tags
    end
  end

  write_state(state)
  return state
end

--- Newest cooled down release matching the plugin's `version`
---@param entry CooldownState
---@param versions TaggedSemver[]
---@return string? commit
local function pick_version(plugin, entry, head, versions)
  local dir = plugin.dir
  local current ---@type TaggedSemver?
  local ready = {}
  for _, version in ipairs(versions) do
    local seen = entry.tags[version.tag]
    if seen then
      if seen.commit == head and (not current or version > current) then
        current = version
      end
      local tagged = tonumber(git(dir, 'for-each-ref', '--format=%(creatordate:unix)', 'refs/tags/' .. version.tag))
      local committed = tonumber(git(dir, 'show', '-s', '--format=%ct', seen.commit))
      if tagged and committed and math.max(seen.time, tagged, committed) <= cutoff() then
        table.insert(ready, version)
      end
    end
  end

  local last = require('lazy.manage.semver').last(ready)
  if not last then
    return
  end
  local commit = entry.tags[last.tag].commit
  if current and last > current or not current and is_ancestor(dir, head, commit) then
    return commit
  end
end

--- Newest cooled down commit on the plugin's branch
---@param entry CooldownState
---@return string? commit
local function pick_commit(plugin, entry, head, upstream)
  local dir = plugin.dir
  local tip ---@type string?
  for _, seen in ipairs(entry.tips) do
    if seen.time <= cutoff() then
      tip = seen.commit
    end
  end
  -- After a force push, only consider what is still part of the branch
  tip = tip and git(dir, 'merge-base', tip, upstream)
  if not tip then
    return
  end

  -- Newest first. A recent commit also rules out everything on top of it.
  local log = git(dir, 'log', '--first-parent', '--no-show-signature', '--format=%H %ct', head .. '..' .. tip) or ''
  local commit ---@type string?
  for hash, time in log:gmatch '(%x+) (%d+)' do
    if tonumber(time) > cutoff() then
      commit = nil
    else
      commit = commit or hash
    end
  end
  if commit and is_ancestor(dir, head, commit) then
    return commit
  end
end

--- Find the updates that have cooled down. Never downgrades.
---@return {plugin: LazyPlugin, from: string, to: string}[] updates
---@return string[] waiting plugins with newer versions that are not taken (yet)
function M.resolve()
  local Git = require 'lazy.manage.git'
  local state = M.observe()
  local updates, waiting = {}, {}

  for _, plugin in ipairs(managed_plugins()) do
    local entry = state[plugin.name]
    local head = git(plugin.dir, 'rev-parse', 'HEAD')
    local target = entry and Git.get_target(plugin).commit
    if head and target and head ~= target then
      local versions = plugin.version and Git.get_versions(plugin.dir, plugin.version) or {}
      local commit
      if #versions > 0 then
        commit = pick_version(plugin, entry, head, versions)
      else
        commit = pick_commit(plugin, entry, head, target)
      end

      if commit and commit ~= head then
        table.insert(updates, { plugin = plugin, from = head, to = commit })
      end
      if (commit or head) ~= target then
        table.insert(waiting, plugin.name)
      end
    end
  end
  return updates, waiting
end

--- Fetch, then update every plugin to its newest cooled down version
function M.update()
  local Manage = require 'lazy.manage'
  Manage.check():wait(vim.schedule_wrap(function()
    local updates, waiting = M.resolve()

    local lines = {}
    for _, update in ipairs(updates) do
      table.insert(lines, ('- %s: %s → %s'):format(update.plugin.name, update.from:sub(1, 7), update.to:sub(1, 7)))
    end
    if #updates == 0 then
      table.insert(lines, 'Nothing to update')
    end
    if #waiting > 0 then
      table.insert(lines, ('Newer versions held back (%d days): %s'):format(M.days, table.concat(waiting, ', ')))
    end
    vim.notify(table.concat(lines, '\n'), vim.log.levels.INFO, { title = 'LazyCooldown' })

    if #updates == 0 then
      return
    end
    -- Restoring writes the lockfile from what actually got checked out
    local Lock = require 'lazy.manage.lock'
    Lock.load()
    local plugins = {}
    for _, update in ipairs(updates) do
      Lock.lock[update.plugin.name] = { branch = require('lazy.manage.git').get_branch(update.plugin), commit = update.to }
      table.insert(plugins, update.plugin)
    end
    Manage.restore { plugins = plugins }
  end))
end

function M.setup()
  vim.api.nvim_create_user_command('LazyCooldown', M.update, { desc = 'Update plugins to versions that have cooled down' })

  -- Keep track of what the background checker and other lazy.nvim commands fetch
  vim.api.nvim_create_autocmd('User', {
    group = vim.api.nvim_create_augroup('batman-lazy-cooldown', { clear = true }),
    pattern = { 'LazyCheck', 'LazyInstall', 'LazyUpdate', 'LazyRestore' },
    callback = vim.schedule_wrap(M.observe),
  })

  -- Make `U` in the Lazy window respect the cooldown. Changing the command table
  -- instead of mapping the key afterwards also covers quickly typed `<leader>lU`.
  local view = require('lazy.view.config').commands
  view.update.key = nil
  view.update.button = nil
  view.cooldown = {
    button = true,
    desc = ('Update plugins to versions that are at least %d days old'):format(M.days),
    id = 3.5,
    key = 'U',
  }
  require('lazy.view.commands').commands.cooldown = M.update
end

return M
