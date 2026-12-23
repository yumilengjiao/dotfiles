-- oil.lua
-- Edit directory listings like ordinary Neovim buffers; :w applies filesystem changes.

local PBM = require('pbm')
local pluginName = 'stevearc/oil.nvim'

local markers = {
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
	csproj = true, fsproj = true, vbproj = true, cabal = true, xcodeproj = true,
}

local function has_project_marker(dir)
	local stat = vim.uv.fs_stat(dir)
	if not stat or stat.type ~= 'directory' then return false end
	for _, marker in ipairs(markers) do
		if vim.uv.fs_stat(vim.fs.joinpath(dir, marker)) then return true end
	end
	for name in vim.fs.dir(dir) do
		if marker_extensions[vim.fs.ext(name)] then return true end
	end
	return false
end

local function project_root_or_dir(dir)
	local root, fallback = nil, dir
	while dir do
		if has_project_marker(dir) then root = dir end
		local parent = vim.fs.dirname(dir)
		if parent == dir then break end
		dir = parent
	end
	return root or fallback
end

local function init()
	local utils = require('utils')
	vim.pack.add({ utils.gh(pluginName) })

	local oil = require('oil')
	local confirmation = require('oil.mutator.confirmation')
	local show_confirmation = confirmation.show
	-- Oil's built-in simple-edit option also skips some moves and copies.
	confirmation.show = function(actions, should_confirm, callback)
		if should_confirm == nil and #actions > 0 and vim.iter(actions):all(function(action)
			return action.type == 'create'
		end) then
			should_confirm = false
		end
		return show_confirmation(actions, should_confirm, callback)
	end

	oil.setup({
		columns = {},
		delete_to_trash = true,
		skip_confirm_for_simple_edits = false,
		view_options = { show_hidden = true },
		win_options = {
			wrap = false,
			signcolumn = 'no',
			cursorline = false,
			cursorcolumn = false,
			foldcolumn = '0',
			spell = false,
			list = false,
			winhighlight = 'Normal:Normal,SignColumn:Normal,EndOfBuffer:Normal',
		},
	})

	local function buffer_dir(buf)
		local dir = oil.get_current_dir(buf)
		if dir then return dir end
		local name = vim.api.nvim_buf_get_name(buf)
		local buftype = vim.bo[buf].buftype
		if buftype == 'terminal' then
			-- Terminal buffer names record the shell's starting directory.
			local cwd = name:match('^term://(.+)//%d+:')
			return cwd and vim.fn.fnamemodify(cwd, ':p')
		end
		if (buftype ~= '' and buftype ~= 'acwrite') or name == '' or name:match('^%a[%w+.-]*://') then
			return nil
		end
		return vim.fn.isdirectory(name) == 1 and name or vim.fs.dirname(name)
	end

	local function open_dir(use_project_root)
		local buf = vim.api.nvim_win_get_buf(0)
		local dir = buffer_dir(buf)
		if not dir then
			vim.notify('Oil: current buffer has no local directory', vim.log.levels.WARN)
			return
		end
		oil.open(use_project_root and project_root_or_dir(dir) or dir)
	end

	vim.keymap.set('n', '<leader>e', function()
		open_dir(false)
	end, { desc = 'Oil: open current directory' })
	vim.keymap.set('n', '<leader>E', function()
		open_dir(true)
	end, { desc = 'Oil: open outermost project root' })
end

PBM:register({
	name = pluginName,
	init = init,
	dependencies = nil,
	options = nil,
})
