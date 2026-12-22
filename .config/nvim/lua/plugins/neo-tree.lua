-- neo-tree.lua
--
-- Neo-tree is a Neovim plugin to browse the file system
-- https://github.com/nvim-neo-tree/neo-tree.nvim

local PBM = require('pbm')
local pluginName = 'nvim-neo-tree/neo-tree.nvim'

local function init()
	local utils = require('utils')
	vim.pack.add({
		utils.gh(pluginName),
		utils.gh('nvim-lua/plenary.nvim'),
		utils.gh('MunifTanjim/nui.nvim'),
	})

	vim.keymap.set('n', '<leader>e', '<Cmd>Neotree toggle<CR>', { desc = 'Toggle NeoTree', silent = true })

	require('neo-tree').setup({
		filesystem = {
			follow_current_file = { enabled = true }, -- 启用跟随当前文件
			leave_dirs_open = true, -- 可选：保持目录展开状态
			window = {
				mappings = {
					['<leader>e'] = 'close_window',
					['l'] = 'open',
					['h'] = 'close_node',
				},
			},
		},
	})
end

PBM:register({
	name = pluginName,
	init = init,
	dependencies = nil,
	options = nil,
})
