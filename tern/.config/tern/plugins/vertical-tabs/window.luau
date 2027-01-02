local ROW = "html.tabs-v #sidebar .tn-vt .nav-row"

-- `data-program` is Tern's own key for coding agents.
local AGENTS = { "claude", "codex", "omp", "hermes", "gemini", "copilot", "cursor-agent", "opencode", "agent" }
-- `data-st` of a pane's icon and the color of its bar. With several agents in
-- a tab, the later entry wins.
local STATES = {
	{ "done", "--accent" },
	{ "working", "--ansi4" },
	{ "failed", "--bad" },
	{ "waiting", "--warn" },
}

-- The status bar on the left edge of a tab row, without its color.
local BAR = "content: ''; position: absolute; left: 0; top: 8px; bottom: 8px; width: 3px; border-radius: 2px;"

local function agent_selector(): string
	local keys: { string } = {}
	for _, program in AGENTS do
		table.insert(keys, `[data-program='{program}']`)
	end
	return `.tn-dk-c:is({table.concat(keys, ", ")})`
end

local AGENT = agent_selector()

-- A bar on a tab row that has a coding agent in any pane, colored by the
-- agent's status. The bar makes the agent icon's own status mark redundant;
-- other programs keep theirs.
local function agent_css(): string
	local agent = AGENT
	-- Built up in order: the later state rules override the earlier ones.
	local rules = {
		`{ROW}:has({agent})::before \{ {BAR} background: var(--agent-bar, var(--ok)); }`,
		`{ROW} {agent}::after \{ display: none; }`,
	}
	for _, state in STATES do
		table.insert(rules, `{ROW}:has({agent}[data-st='{state[1]}']) \{ --agent-bar: var({state[2]}); }`)
	end
	return table.concat(rules, "\n")
end

tern.css("agents", agent_css())

local function home_relative(cwd: string): string
	local home = tern.getenv("HOME") or tern.getenv("USERPROFILE")
	if home and home ~= "" and string.sub(cwd, 1, #home) == home then
		local rest = string.sub(cwd, #home + 1)
		if rest == "" or string.find(rest, "^[/\\]") then
			return "~" .. rest
		end
	end
	return cwd
end

-- Title events arrive many times a second from a busy agent; the sheet is
-- replaced only when a directory line changes, hence the remembered source.
local installed = ""

-- Puts each tab's directory under its title. A row is found by the icon of
-- the tab's focused pane (`[data-pane]`).
local function update(cx: WindowCx)
	local rules: { string } = {}
	for _, tab in cx.session:tabs() do
		if tab.cwd ~= "" then
			local text = string.gsub(home_relative(tab.cwd), '[\\"]', "\\%0")
			table.insert(rules, `{ROW}:has(.tn-dk-c[data-pane='{tab.pane}']) .vtx::after \{ content: "{text}"; }`)
		end
	end
	local source = table.concat(rules, "\n")
	if source ~= installed then
		installed = source
		tern.css("cwd", source)
	end
end

tern.on("window_start", update)
-- `title` also covers tabs that arrive from the daemon, which fire no
-- `tab_created`.
for _, event in { "focus", "pane_created", "pane_closed", "tab_created", "tab_closed", "cwd", "title" } do
	tern.on(event, function(_ev, cx)
		update(cx)
	end)
end
-- A reload need not emit window_start.
tern.timer(0, function(cx)
	if cx then
		update(cx)
	end
end)

-- A faint bar on a tab row with a hibernated pane, unless an agent in another
-- of its panes has a status to show. A hibernated pane's icon reads as a
-- shell's until its tab is opened, then as its agent's although the pane wakes
-- only on input. A working agent is awake even if the last poll says otherwise.
-- Neither events nor the plugin API report hibernation, so the daemon is
-- polled. `tern inspect` lists the panes of every window on this machine;
-- panes on remote hosts aren't covered.
-- Starting the process blocks the UI thread and can overrun the call's budget,
-- so no poll runs during load, and each one schedules the next before it.
local POLL_MS = 3000
local installed_hibernated = ""

local function poll_hibernated()
	tern.timer(POLL_MS, poll_hibernated)
	tern.process.run({ "tern", "inspect", "--json" }, { timeout_ms = 2000 }, function(result)
		if result.status == 0 then
			local keys: { string } = {}
			for _, pane in tern.json.decode(result.stdout).panes do
				if pane.hibernated then
					table.insert(keys, string.format("[data-pane='%.0f']", pane.pane))
				end
			end
			local source = ""
			if #keys > 0 then
				local asleep = `:is({table.concat(keys, ", ")})`
				local awake_agent = `{AGENT}:is(:not({asleep}), [data-st='working'])`
				source = `{ROW}:has(.tn-dk-c{asleep}):not(:has({awake_agent}))::before \{ {BAR} background: var(--l2); }`
			end
			if source ~= installed_hibernated then
				installed_hibernated = source
				tern.css("hibernated", source)
			end
		end
	end)
end

tern.timer(POLL_MS, poll_hibernated)

-- Collapsed mode: the tab list shrinks to a rail of icons. The rules live in
-- a sheet that is installed only while collapsed, since a style sheet can't
-- toggle itself. The state is kept in tern.kv, so it outlasts reloads and
-- restarts.
local COLLAPSED_CSS = [=[
html.tabs-v { --vt-w: 68px; }
html.tabs-v #sidebar .tn-vt .nav-row > :not(.tn-tab-icon),
html.tabs-v #sidebar .tn-vt .nav-head,
html.tabs-v #sidebar .tn-vt-find,
html.tabs-v #sidebar > .tn-up > .lbl,
html.tabs-v #tabbar .tn-session-tab .nm,
html.tabs-v #tabbar .tn-peers,
html.tabs-v #tabbar .tb-files,
html.tabs-v #tabbar .tb-set,
html.tabs-v #tabbar .tn-ib-badge {
	display: none !important;
}
html.tabs-v #sidebar .tn-vt .nav-row {
	height: 52px;
	padding: 0;
	gap: 0;
	justify-content: center;
}
/* Tern insets the update button 4px further than the tab rows, so it is that
   much narrower on each side to share their center. */
html.tabs-v #sidebar > .tn-up {
	justify-content: center;
	width: 44px;
	padding: 0;
	gap: 0;
}
/* The session switcher and new-tab button share the rail's width; the account
   avatar, hidden above, leaves no room for a third. */
html.tabs-v #tabbar .tb-in {
	justify-content: center;
	gap: 4px;
}
html.tabs-v #tabbar .tb-in > :is(.tn-session-tab, .tb-add) {
	flex: none;
	margin: 0;
}
]=]

local function apply_collapsed()
	tern.css("collapsed", if tern.kv.get("collapsed") == true then COLLAPSED_CSS else "")
end

tern.command({
	id = "collapse",
	title = "Collapse or expand the tab list",
	icon = "sidebar",
	run = function(_cx)
		tern.kv.set("collapsed", tern.kv.get("collapsed") ~= true)
		apply_collapsed()
	end,
})

apply_collapsed()
