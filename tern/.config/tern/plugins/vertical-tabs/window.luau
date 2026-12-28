-- Gives each tab row three fixed lines: the title on up to two, then the
-- tab's directory. The title comes from the tab_title formatter; the
-- directory is a ::after of the row's label, generated as CSS for the pane
-- whose icon the row shows (`[data-pane]`), so the style sheet can set it in
-- a smaller, secondary-colored type. Both are cut at the row's edge.
--
-- The tab list's text is monospace, so WIDTH, the characters that fit on a
-- line, follows from `--vt-w` in vertical-tabs.css (26 at 320px with 36px icons) and the UI
-- font size.
local WIDTH = 26

local function cut(s: string, n: number): (string, string)
	local len = utf8.len(s) or #s
	if len <= n then
		return s, ""
	end
	local at = utf8.offset(s, n + 1) or (#s + 1)
	return string.sub(s, 1, at - 1), string.sub(s, at)
end

-- Breaks at the last space within WIDTH when there is one, else mid-word.
local function wrap(title: string): (string, string)
	local head, rest = cut(title, WIDTH)
	if rest == "" then
		return head, ""
	end
	local space = string.find(head, " [^ ]*$")
	if space and space > 1 and string.sub(rest, 1, 1) ~= " " then
		rest = string.sub(head, space + 1) .. rest
		head = string.sub(head, 1, space - 1)
	end
	rest = string.gsub(rest, "^ +", "")
	local line2, over = cut(rest, WIDTH)
	if over ~= "" then
		line2 = cut(line2, WIDTH - 1) .. "…"
	end
	return head, line2
end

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

tern.chrome.tab_title(function(tab)
	if tab.cwd == "" then
		return nil
	end
	local title = tab.name or tab.title
	if title == "" then
		title = tab.program
	end
	local line1, line2 = wrap((string.gsub(title, "%s+", " ")))
	return line1 .. "\n" .. line2
end)

-- A tab describes its focused pane; the pane with the same directory,
-- program and title is that pane (another with all three equal shows the
-- same directory anyway).
local function update(cx: WindowCx)
	local panes = cx.session:panes()
	local seen: { [number]: boolean } = {}
	local rules: { string } = {}
	for _, tab in cx.session:tabs() do
		if tab.cwd ~= "" then
			for _, pane in panes do
				if pane.cwd == tab.cwd and pane.program == tab.program and pane.title == tab.title and not seen[pane.pane] then
					seen[pane.pane] = true
					local text = string.gsub(home_relative(tab.cwd), '[\\"]', "\\%0")
					table.insert(
						rules,
						string.format(
							"html.tabs-v #sidebar .tn-vt .nav-row:has(.tn-dk-c[data-pane='%d']) .lbl::after { content: \"\\A %s\"; }",
							pane.pane,
							text
						)
					)
				end
			end
		end
	end
	tern.css("cwd", table.concat(rules, "\n"))
end

tern.on("window_start", update)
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

-- Collapsed mode: the tab list shrinks to a rail of icons. The rules live in
-- a sheet that is installed only while collapsed, since a style sheet can't
-- toggle itself. The state is kept in tern.kv, so it outlasts reloads and
-- restarts.
local COLLAPSED_CSS = [=[
html.tabs-v { --vt-w: 68px; }
html.tabs-v #sidebar .tn-vt .nav-row .lbl,
html.tabs-v #sidebar .tn-vt .nav-row .tn-tx,
html.tabs-v #sidebar .tn-vt .nav-head,
html.tabs-v #sidebar .tn-vt-find,
html.tabs-v #tabbar .tn-session-tab .nm,
html.tabs-v #tabbar .tb-files,
html.tabs-v #tabbar .tb-set,
html.tabs-v #tabbar .tn-ib-badge {
	display: none !important;
}
html.tabs-v #sidebar .tn-vt .nav-row {
	height: 52px;
	padding: 0;
	justify-content: center;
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
