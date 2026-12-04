-- Neovim 0.12+: built-in LSP, completion and vim.pack do most of the work.
-- Built-in LSP keys: K hover, grn rename, gra action, grr refs, gri impl, gO symbols, [d ]d diagnostics.
vim.g.mapleader = ' '
local o = vim.opt
o.number, o.relativenumber = true, true
o.signcolumn = 'yes'
o.ignorecase, o.smartcase = true, true
o.expandtab, o.shiftwidth, o.tabstop = true, 2, 2
o.undofile = true
o.clipboard = 'unnamedplus'
o.splitright, o.splitbelow = true, true
o.scrolloff = 8
o.updatetime = 250
o.autoread = true -- agents edit files under you; pick up their changes
o.completeopt = 'menuone,noselect,popup,fuzzy'
o.winborder = 'rounded'
vim.api.nvim_create_autocmd({ 'FocusGained', 'BufEnter', 'CursorHold' }, { command = 'silent! checktime' })

vim.pack.add({
  'https://github.com/ibhagwan/fzf-lua',
  'https://github.com/neovim/nvim-lspconfig', -- server definitions only
  { src = 'https://github.com/nvim-treesitter/nvim-treesitter', version = 'main' },
})

-- Treesitter: install parsers for the languages you use, highlight when a parser exists.
local parsers = { 'bash', 'css', 'go', 'html', 'javascript', 'json', 'lua', 'markdown', 'python', 'tsx', 'typescript', 'yaml' }
require('nvim-treesitter').install(parsers)
vim.api.nvim_create_autocmd('FileType', {
  callback = function(ev) pcall(vim.treesitter.start, ev.buf) end,
})

-- LSP: enable only servers whose binary is installed, so a missing one is silent.
local servers = {
  vtsls = 'vtsls', basedpyright = 'basedpyright-langserver', ruff = 'ruff',
  gopls = 'gopls', lua_ls = 'lua-language-server', bashls = 'bash-language-server',
}
for name, bin in pairs(servers) do
  if vim.fn.executable(bin) == 1 then vim.lsp.enable(name) end
end
vim.lsp.config('lua_ls', { settings = { Lua = { workspace = { library = vim.api.nvim_get_runtime_file('', true) } } } })
vim.api.nvim_create_autocmd('LspAttach', {
  callback = function(ev)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if client and client:supports_method('textDocument/completion') then
      vim.lsp.completion.enable(true, client.id, ev.buf, { autotrigger = true })
    end
  end,
})
vim.diagnostic.config({ virtual_text = true })

local fzf = require('fzf-lua')
local map = vim.keymap.set
map('n', '<leader>f', fzf.files, { desc = 'Files' })
map('n', '<leader>z', fzf.live_grep_native, { desc = 'Live grep' })
map('n', '<leader>/', fzf.grep_curbuf, { desc = 'Grep buffer' })
map('n', '<leader>b', fzf.buffers, { desc = 'Buffers' })
map('n', '<leader>h', fzf.helptags, { desc = 'Help' })
map('n', '<leader>k', fzf.keymaps, { desc = 'Keymaps' })
map('n', '<leader>r', fzf.resume, { desc = 'Resume picker' })
map('n', '<leader>gs', fzf.git_status, { desc = 'Git status' })
map('n', '<leader>gc', fzf.git_commits, { desc = 'Git commits' })
map('n', '<leader>s', fzf.lsp_document_symbols, { desc = 'Symbols' })
map('n', '<leader>d', fzf.diagnostics_workspace, { desc = 'Diagnostics' })
map('n', '<leader>=', function() vim.lsp.buf.format() end, { desc = 'Format' })
map('n', '<leader>u', function() vim.pack.update() end, { desc = 'Update plugins' })
map('n', '<leader>e', '<cmd>Explore<cr>', { desc = 'File browser' })
map('n', '<Esc>', '<cmd>nohlsearch<cr>')
