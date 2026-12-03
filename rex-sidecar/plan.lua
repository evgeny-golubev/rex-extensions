-- The plan a session runs with an exec skill, for the Session tab's Plan box.
-- What the session did with it comes from its transcript, its tasks from the
-- plan file. Plain Lua: panel.lua loads it with dofile.

local M = {}

--- How long a finished or quiet plan stays on show, in seconds.
M.recent = 600

--- The most task lines the box shows.
M.rows = 8

local skills = { ["rex-flow:exec"] = true, ["planning:exec"] = true }

--- The plan run that skill `name` starts with `args`, or nil for another
--- skill. Without a path in `args`, M.touch finds it.
function M.start(name, args, cwd, at)
	name = tostring(name or ""):gsub("^/", "")
	if not skills[name] then
		return nil
	end
	return { path = tostring(args or ""):match("([^%s'\"]+%.md)"), cwd = cwd, at = at, last = at }
end

--- Notes a tool call of the session at `at`: whether it works on the plan.
function M.touch(plan, input, at)
	local text = table.concat({ tostring(input.file_path or ""), tostring(input.command or ""), tostring(input.prompt or "") }, "\n")
	if not plan.path then
		plan.path = text:match("([^%s'\"`]*docs/plans/[%w._-]+%.md)")
	end
	if plan.path and text:find(plan.path:match("[^/]+$"), 1, true) then
		plan.last = at or plan.last
	end
end

--- Whether `command` moves the plan to completed/.
function M.finishes(plan, command)
	command = tostring(command or "")
	return plan.path ~= nil and not plan.done_at and command:find("plans/completed", 1, true) ~= nil and (" " .. command):find("[%s;&(]mv%s") ~= nil
end

--- A plan's tasks from its `### Task N: title` sections, each with its
--- checkbox counts. A section ends at the next `##` or `###` heading.
function M.parse(text)
	local plan = { tasks = {}, done = 0, total = 0 }
	local task
	for line in (text or ""):gmatch("[^\n]*") do
		if line:match("^###?%s") then
			local id, title = line:match("^###%s+Task%s+(%w+):%s*(.-)%s*$")
			task = nil
			if id then
				task = { id = id, title = title, done = 0, total = 0 }
				plan.tasks[#plan.tasks + 1] = task
			end
		elseif task then
			local mark = line:match("^%s*[-*]%s+%[([ xX])%]")
			if mark then
				local on = mark ~= " " and 1 or 0
				task.total, plan.total = task.total + 1, plan.total + 1
				task.done, plan.done = task.done + on, plan.done + on
			end
		end
	end
	return plan
end

local function read(path)
	local f = io.open(path, "rb")
	if not f then
		return nil
	end
	local text = f:read("*a")
	f:close()
	return text
end

--- The plan's progress from its file, first in `root` (the agent's repository
--- or worktree), then in the folder the run started in; its second value tells
--- whether it's in completed/. Nil when there's no file.
function M.load(plan, root)
	if not plan.path then
		return nil
	end
	local bases = plan.path:sub(1, 1) == "/" and { "" } or { (root or "") .. "/", (plan.cwd or "") .. "/" }
	local moved = plan.path:gsub("([^/]+)$", "completed/%1")
	for _, base in ipairs(bases) do
		for _, completed in ipairs({ false, true }) do
			local text = read(base .. (completed and moved or plan.path))
			if text then
				return M.parse(text), completed
			end
		end
	end
end

--- The numbers of the tasks whose subagents run, from their descriptions.
local function running_tasks(plan, agents, live)
	local set = {}
	for _, a in ipairs(agents or {}) do
		if (a.start or 0) >= (plan.at or 0) - 5 and live(a) then
			local id = tostring(a.description or ""):match("[Tt]ask%s+(%w+)")
			if id then
				set[id] = true
			end
		end
	end
	return set
end

--- What the box shows, or nil when the plan neither runs nor just ended.
--- `o`: root, agents, live (whether a subagent runs), working (whether the
--- turn the plan was last worked on still runs), now.
function M.view(plan, o)
	local active = o.working
	for _, a in ipairs(o.agents or {}) do
		active = active or ((a.start or 0) >= (plan.at or 0) - 5 and o.live(a))
	end
	local recent = o.now - (plan.done_at or plan.last or 0) <= M.recent
	if not recent and not active then
		return nil
	end
	local progress, done = M.load(plan, o.root)
	if not progress or (done and not recent) then
		return nil
	end
	local running = done and {} or running_tasks(plan, o.agents, o.live)
	local tasks = {}
	for _, t in ipairs(progress.tasks) do
		local state = (t.total > 0 and t.done == t.total) and "done" or running[t.id] and "running" or "waiting"
		tasks[#tasks + 1] = { id = t.id, title = t.title, state = state }
	end
	return {
		name = plan.path:match("[^/]+$"):gsub("%.md$", ""),
		done = progress.done,
		total = progress.total,
		tasks = tasks,
		phase = not done and plan.phase or nil,
		state = done and "done" or active and "running" or "paused",
	}
end

--- The tasks the box lists, in plan order, and how many done and waiting ones
--- it leaves out: a long plan keeps its running tasks, then the next waiting.
function M.shown(tasks)
	if #tasks <= M.rows then
		return tasks, 0, 0
	end
	local room = M.rows - 1
	for _, t in ipairs(tasks) do
		room = room - (t.state == "running" and 1 or 0)
	end
	local out, done, waiting = {}, 0, 0
	for _, t in ipairs(tasks) do
		if t.state == "running" then
			out[#out + 1] = t
		elseif t.state == "done" then
			done = done + 1
		elseif room > 0 then
			room = room - 1
			out[#out + 1] = t
		else
			waiting = waiting + 1
		end
	end
	return out, done, waiting
end

--- A fingerprint of a view, to tell when the box changes.
function M.signature(view)
	if not view then
		return ""
	end
	local parts = { view.name, view.state, view.phase or "", view.done, view.total }
	for _, t in ipairs(view.tasks) do
		parts[#parts + 1] = t.state
	end
	return table.concat(parts, ":")
end

return M
