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

	-- 从当前文件目录逐级向外检查；保留最外层匹配到的项目/工作区根。
	local exact_markers = {
		'.git', '.hg', '.svn', '.jj', 'flake.nix', 'flake.lock', 'go.work',
		'pnpm-workspace.yaml', 'lerna.json', 'nx.json', 'settings.gradle',
		'settings.gradle.kts', 'gradlew', 'mvnw', '.mvn', 'MODULE.bazel',
		'WORKSPACE.bazel', 'cabal.project', 'dune-project', 'global.json',
		'package.json', 'tsconfig.json', 'pyproject.toml', 'setup.py', 'setup.cfg',
		'requirements.txt', 'Pipfile', 'Cargo.toml', 'build.zig', 'build.zig.zon',
		'go.mod', 'pom.xml', 'build.gradle', 'build.gradle.kts', 'build.sbt',
		'build.xml', 'configure.ac', 'composer.json', 'Gemfile', 'stack.yaml',
		'Project.toml', 'rebar.config', 'shard.yml', 'project.clj', 'deps.edn',
		'deno.json', 'deno.jsonc', 'vcpkg.json', 'CMakePresets.json', 'Package.swift',
		'pubspec.yaml', 'mix.exs', 'Makefile', 'CMakeLists.txt', 'meson.build',
		'justfile', 'Justfile', 'Taskfile.yml',
	}
	local marker_extensions = {
		sln = true, slnx = true, ['code-workspace'] = true,
		csproj = true, fsproj = true, vbproj = true, cabal = true,
		xcodeproj = true,
	}

	local function project_root_or_cwd()
		local path = vim.api.nvim_buf_get_name(0)
		if path == '' then
			path = vim.fn.getcwd()
		elseif vim.fn.isdirectory(path) == 0 then
			path = vim.fs.dirname(path)
		end

		local outermost_root
		while path do
			local has_marker = false
			for _, marker in ipairs(exact_markers) do
				if vim.uv.fs_stat(vim.fs.joinpath(path, marker)) then
					has_marker = true
					break
				end
			end
			if not has_marker then
				local scan = vim.uv.fs_scandir(path)
				if scan then
					while true do
						local name = vim.uv.fs_scandir_next(scan)
						if not name then break end
						if marker_extensions[vim.fs.ext(name)] then
							has_marker = true
						break
						end
					end
				end
			end
			if has_marker then outermost_root = path end

			local parent = vim.fs.dirname(path)
			if not parent or parent == path then break end
			path = parent
		end

		return outermost_root or vim.fn.getcwd()
	end

	vim.keymap.set('n', '<leader>e', function()
		require('neo-tree.command').execute({
			action = 'focus',
			toggle = true,
			source = 'filesystem',
			dir = project_root_or_cwd(),
		})
	end, { desc = 'Toggle NeoTree at project root', silent = true })

	require('neo-tree').setup({
		filesystem = {
			bind_to_cwd = false,
			follow_current_file = {
				enabled = true,
				leave_dirs_open = true, -- 可选：保持目录展开状态
			}, -- 启用跟随当前文件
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
