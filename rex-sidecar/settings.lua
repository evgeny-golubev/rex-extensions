-- The extension's settings.json, and the file a palette action leaves for the
-- watcher: Rex has no way for an action to message a running script.
local M = {}

local function read_json(path)
	local f = io.open(path, "r")
	if not f then
		return nil
	end
	local text = f:read("*a")
	f:close()
	local value = rex.json.decode(text)
	return type(value) == "table" and value or nil
end

--- Written whole and renamed into place, so a reader never sees half a file.
local function write_json(path, value)
	local tmp = path .. ".tmp"
	local f = assert(io.open(tmp, "w"))
	f:write(assert(rex.json.encode(value, { indent = true })), "\n")
	f:close()
	assert(os.rename(tmp, path))
end

function M.auto_show(base)
	local settings = read_json(base .. "settings.json") or {}
	return settings.auto_show ~= false
end

function M.set_auto_show(base, on)
	local settings = read_json(base .. "settings.json") or {}
	settings.auto_show = on
	write_json(base .. "settings.json", settings)
end

function M.tree(base)
	local settings = read_json(base .. "settings.json") or {}
	return settings.tree == true
end

function M.set_tree(base, on)
	local settings = read_json(base .. "settings.json") or {}
	settings.tree = on
	write_json(base .. "settings.json", settings)
end

--- Section name -> true, for the sections folded in the panel.
function M.folded(base)
	local settings = read_json(base .. "settings.json") or {}
	return type(settings.folded) == "table" and settings.folded or {}
end

--- Read again first: other panes change the same list.
function M.set_folded(base, name, on)
	local settings = read_json(base .. "settings.json") or {}
	settings.folded = type(settings.folded) == "table" and settings.folded or {}
	settings.folded[name] = on or nil
	write_json(base .. "settings.json", settings)
end

--- Folder path -> true, for the folders folded in a repository's tree.
function M.folded_dirs(base, root)
	local settings = read_json(base .. "settings.json") or {}
	local roots = type(settings.folded_dirs) == "table" and settings.folded_dirs or {}
	return type(roots[root]) == "table" and roots[root] or {}
end

function M.set_folded_dir(base, root, path, on)
	local settings = read_json(base .. "settings.json") or {}
	settings.folded_dirs = type(settings.folded_dirs) == "table" and settings.folded_dirs or {}
	local dirs = type(settings.folded_dirs[root]) == "table" and settings.folded_dirs[root] or {}
	dirs[path] = on or nil
	settings.folded_dirs[root] = next(dirs) and dirs or nil
	write_json(base .. "settings.json", settings)
end

--- Whether to offer installing leaf when it's missing; "Don't ask again"
--- turns it off.
function M.leaf_ask(base)
	local settings = read_json(base .. "settings.json") or {}
	return settings.leaf_ask ~= false
end

function M.set_leaf_ask(base, on)
	local settings = read_json(base .. "settings.json") or {}
	settings.leaf_ask = on
	write_json(base .. "settings.json", settings)
end

--- The tabs after Session, in the order shown, and the hidden ones: tab name ->
--- true.
function M.tabs(base)
	local settings = read_json(base .. "settings.json") or {}
	local tabs = type(settings.tabs) == "table" and settings.tabs or {}
	local order = type(tabs.order) == "table" and tabs.order or { "Changes", "Artifacts" }
	local hidden = type(tabs.hidden) == "table" and tabs.hidden or {}
	-- Session was called Info before 1.7.
	for i, name in ipairs(order) do
		if name == "Info" then
			order[i] = "Session"
		end
	end
	hidden.Info = nil
	return order, hidden
end

function M.set_tabs(base, order, hidden)
	local settings = read_json(base .. "settings.json") or {}
	settings.tabs = { order = order, hidden = hidden }
	write_json(base .. "settings.json", settings)
end

--- Directory -> { Lua pattern -> link basis }, for the Artifacts tab and the
--- Search Panel.
function M.link_patterns(base)
	local settings = read_json(base .. "settings.json") or {}
	return type(settings.link_patterns) == "table" and settings.link_patterns or {}
end

function M.request_toggle(base, session_id, block_id)
	write_json(base .. "toggle-request.json", { session_id = session_id, block_id = block_id })
end

function M.take_toggle_request(base)
	local path = base .. "toggle-request.json"
	local request = read_json(path)
	os.remove(path)
	return request
end

return M
