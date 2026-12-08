--- Scopes LSP roots and LSP picker results to the current git worktree when
--- worktrees live under `<repo>/.worktrees/<branch>`.
local M = {}

---@param path string
---@return string? base repository root holding the `.worktrees` dir
---@return string? tree worktree dir containing `path`
local function split(path)
  local base, name = path:match '^(.-)/%.worktrees/([^/]+)/'
  if not base then return nil, nil end
  return base, base .. '/.worktrees/' .. name
end

---@param bufnr integer
---@return string
local function buf_path(bufnr) return vim.fs.normalize(vim.api.nvim_buf_get_name(bufnr)) end

--- Narrows `root` to the buffer's worktree dir when `root` is an ancestor of it.
---@param bufnr integer
---@param root string?
---@return string?
function M.clamp_root(bufnr, root)
  local _, tree = split(buf_path(bufnr))
  if tree and root and vim.startswith(tree, vim.fs.normalize(root) .. '/') then return tree end
  return root
end

--- Telescope `file_ignore_patterns` that hide files outside the buffer's own tree:
--- every `.worktrees` path for a main checkout, and the main checkout plus sibling
--- worktrees for a buffer inside a worktree.
---@param bufnr? integer defaults to the current buffer
---@return string[]
function M.ignore_patterns(bufnr)
  local base, tree = split(buf_path(bufnr or 0))
  if not base then return { '/%.worktrees/' } end

  local patterns = {}
  for name, type in vim.fs.dir(base) do
    if name ~= '.worktrees' then table.insert(patterns, '^' .. vim.pesc(base .. '/' .. name) .. (type == 'directory' and '/' or '$')) end
  end
  for name in vim.fs.dir(base .. '/.worktrees') do
    local path = base .. '/.worktrees/' .. name
    if path ~= tree then table.insert(patterns, '^' .. vim.pesc(path) .. '/') end
  end
  return patterns
end

--- Wraps the `root_dir` of every enabled LSP config with [M.clamp_root], so a buffer
--- in a worktree gets a client rooted at that worktree rather than the main checkout.
--- Call before the first `vim.lsp.enable()` so this FileType handler runs first.
function M.setup_lsp()
  local wrapped = {}
  vim.api.nvim_create_autocmd('FileType', {
    group = vim.api.nvim_create_augroup('custom-worktree-lsp-root', { clear = true }),
    callback = function()
      for _, config in ipairs(vim.lsp.get_configs { enabled = true }) do
        local name, orig, markers = config.name, config.root_dir, config.root_markers
        if name and not wrapped[name] and type(orig) ~= 'string' and (orig or markers) then
          wrapped[name] = true
          vim.lsp.config(name, {
            root_dir = function(bufnr, on_dir)
              local function done(root) on_dir(M.clamp_root(bufnr, root)) end
              if orig then
                orig(bufnr, done)
              else
                done(vim.fs.root(bufnr, markers))
              end
            end,
          })
        end
      end
    end,
  })
end

return M
