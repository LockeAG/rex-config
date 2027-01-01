local ghostty_themes = "/Applications/Ghostty.app/Contents/Resources/ghostty/themes/"
local terminal = "com.superlogical.terminal"
local shell = "com.superlogical.terminal.shell"

rex.action{
  name = "theme_tokyonight",
  title = "Theme: Tokyo Night",
  category = "Appearance",
  keywords = "tokyonight ghostty",
  run = function()
    rex.client.queue("client.theme.import", { path = ghostty_themes .. "TokyoNight Night" })
  end,
}

local function cwd_of(ctx, api)
  if not ctx.block_id then return nil end
  local r = (api or rex).block.call(terminal, "pwd", { session_id = ctx.session_id, block_id = ctx.block_id })
  local url = r and (r.pwd or r.url)
  return url and (url:gsub("^file://[^/]*", "")) or nil
end

-- Pressing a popup's key again closes it rather than stacking a second one. It
-- opens in the tab of the pane that has the key press: with two apps attached,
-- the session's active tab can be the one the other app shows.
local function popup(ctx, label, command, bounds, api)
  api = api or rex
  local list = api.call("session.list_blocks", { session_id = ctx.session_id })
  local window_id
  for _, b in ipairs(list and list.blocks or {}) do
    if b.label == label and b.placement ~= "detached" then
      return api.call("block.close", { session_id = ctx.session_id, block_id = b.block_id })
    end
    if b.block_id == ctx.block_id then window_id = b.window_id end
  end
  local made, err = api.session.new_layer{
    session_id = ctx.session_id,
    window_id = window_id,
    bounds = bounds or { 0.05, 0.05, 0.9, 0.9 },
    focus = true,
    layout = rex.layout.block{
      flavor = shell,
      label = label,
      options = { command = command, cwd = cwd_of(ctx, api) },
    },
  }
  if err then error(err, 0) end
  -- A picker that closes gives the focus back to the pane under the popup,
  -- about 0.15 seconds after the popup opens. Take it again when that happens.
  for _ = 1, 8 do
    rex.exec({ "/bin/sleep", "0.1" })
    local view = api.session.view{ session_id = ctx.session_id }
    for _, w in ipairs(view and view.windows or {}) do
      if w.window_id == window_id and w.focused_block_id == ctx.block_id then
        api.session.focus_block{ session_id = ctx.session_id, block_id = made.block_ids[1] }
        return
      end
    end
  end
end

local home = os.getenv("HOME")

-- Yours to change: an Obsidian vault, a Markdown file of kubectl commands and
-- the folder where agents leave scripts for you to approve. That folder sits in
-- the home of the Mac that owns the session, so its path starts after the home.
local vault = home .. "/Obsidian/Notes"
local cheatsheet = home .. "/.dotfiles/cheatsheets/kubectl.md"
local jikko_dir = "/.cache/jikko"

local function run_lines(argv, timeout)
  local r = rex.exec(argv, { timeout = timeout or 5 })
  local out = {}
  if r and r.ok then
    for line in r.stdout:gmatch("[^\n]+") do out[#out + 1] = line end
  end
  return out
end

local function type_into(ctx, text)
  rex.block.call(terminal, "write", { block_id = ctx.block_id, data = text })
end

rex.action{
  name = "notes",
  title = "Notes",
  category = "Tools",
  run = function()
    local rows = {}
    for _, line in ipairs(run_lines({ "/usr/bin/find", vault, "-name", "*.md", "!", "-name", "_index.md",
      "!", "-path", "*/raw/processed/*", "-exec", "/usr/bin/stat", "-f", "%m%t%Sm%t%N", "-t", "%Y-%m-%d",
      "{}", "+" }, 15)) do
      local m, date, path = line:match("^(%d+)\t([^\t]+)\t(.+)$")
      if m then
        rows[#rows + 1] = { m = tonumber(m), date = date, rel = (path:sub(#vault + 2):gsub("%.md$", "")) }
      end
    end
    table.sort(rows, function(a, b) return a.m > b.m end)
    local items = {}
    for i = 1, math.min(#rows, 2000) do
      items[i] = { id = rows[i].rel, title = rows[i].rel, detail = rows[i].date, icon = "document" }
    end
    local picked = rex.ui.pick{ title = "Notes", placeholder = "Search notes, newest first", items = items }
    if picked == nil then return end
    rex.exec({ "/opt/homebrew/bin/obsidian-cli", "open", vault:match("([^/]+)$") .. "/" .. picked }, { timeout = 5 })
  end,
}

rex.action{
  name = "kcheat",
  title = "Kubectl Cheatsheet",
  category = "Tools",
  run = function(ctx)
    local f = io.open(cheatsheet)
    if not f then error("kcheat: no cheatsheet at " .. cheatsheet, 0) end
    local items, seen, section, desc, fence = {}, {}, "", "", false
    for line in f:lines() do
      local hashes, heading = line:match("^(#+)%s+(.+)")
      if hashes and (#hashes == 2 or #hashes == 3) then section = heading end
      if line:match("^```") then
        fence, desc = not fence, ""
      elseif fence then
        local comment = line:match("^# (.+)")
        if comment then
          desc = comment
        elseif line:match("^%s*$") then
          desc = ""
        else
          local cmd = (line:gsub("%s%s+#.*$", "")):match("^%s*(.-)%s*$")
          if cmd:match("^kubectl") and not seen[cmd] then
            seen[cmd] = true
            items[#items + 1] = { id = cmd, title = cmd, subtitle = desc ~= "" and desc or section,
              detail = section, icon = "terminal" }
          end
        end
      end
    end
    f:close()
    local cmd = rex.ui.pick{ title = "kubectl", placeholder = "Search kubectl commands", items = items }
    if cmd == nil then return end
    type_into(ctx, cmd)
  end,
}

-- The picker has no sections, so a divider is an ordinary row. Its ID is the ID
-- of the first item below it with a "|" in front, which keeps IDs unique and
-- makes Enter on a divider open that item.
local function divided(groups)
  local all = {}
  for _, g in ipairs(groups) do
    if #all > 0 and #g > 0 then
      all[#all + 1] = { id = "|" .. g[1].id, title = "────  " .. g.title .. "  ────" }
    end
    for _, item in ipairs(g) do all[#all + 1] = item end
  end
  return all
end

local function undivided(pick)
  return (pick:gsub("^|", ""))
end

-- Fields are split by "¦" because rex.exec.session turns tabs into spaces.
local jikko_list = [[
exec 2>&1
PATH=/usr/bin:/bin:/usr/sbin:/sbin:$PATH
printf 'H¦%s\n' "$(hostname -s)"
cd "$HOME$1" || exit 1
now=$(date +%s)
for f in $(ls -t); do
  case $f in
    *.fish|*.sh|*.bash|*.zsh) [ -f "$f" ] && printf 'Q¦%s¦%s¦%s¦%s\n' "$f" \
      "$((now - $(stat -f %m "$f")))" "$(($(wc -l < "$f")))" "$(head -n 1 "$f")" ;;
  esac
done
for f in $(ls -t done 2>/dev/null | grep -E '\.(rc[0-9]+\.txt|taken)$' | head -n 20); do
  log=$(grep -o -m 1 'tee [^ |;]*' "done/$f" | cut -c 5-)
  case $log in "~/"*) log="$HOME/${log#\~/}" ;; esac
  [ -f "$log" ] || log="$PWD/done/$f"
  printf 'D¦%s¦%s¦%s¦%s\n' "$f" "$((now - $(stat -f %m "done/$f")))" "$log" "$(head -n 1 "done/$f")"
done
]]

local function ago(secs)
  secs = tonumber(secs) or 0
  if secs < 60 then return "now" end
  if secs < 3600 then return math.floor(secs / 60) .. "m" end
  if secs < 86400 then return math.floor(secs / 3600) .. "h" end
  return math.floor(secs / 86400) .. "d"
end

local host_path = home .. "/.cargo/bin:" .. home .. "/.local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin"

local function exec_here(argv, timeout)
  local r, err = rex.exec(argv, { timeout = timeout, env = { PATH = host_path } })
  if not r then return nil, err end
  return { ok = r.ok, code = r.code, output = r.stdout .. r.stderr, timed_out = r.timed_out, truncated = false }
end

-- Runs a command on the Mac that owns the session. Rex builds without
-- rex.exec.session fall back to the host_exec action below, on that Mac.
local function host_exec(ctx, argv, timeout)
  local ok, session = pcall(function() return rex.exec.session end)
  if ok and type(session) == "function" then
    return session(argv, { block = ctx.block_id, timeout = timeout })
  end
  if not ctx.server then return exec_here(argv, timeout) end
  local r, err = rex.server(ctx.server).call("client.action", { action = "host_exec",
    args = { argv = argv, timeout = timeout } })
  if not r then return nil, err end
  return r.result
end

rex.action{
  name = "host_exec",
  title = "Host Exec",
  category = "Popups",
  run = function(_, args)
    local argv = args and args.argv or {}
    -- Other clients can call this action, so it takes two commands only.
    if argv[1] ~= "gha" and argv[3] ~= jikko_list then error("host_exec runs only gha and the jikko list", 0) end
    return exec_here(argv, args.timeout)
  end,
}

-- A script's first line says what it does. A trailing "Log: file.log" is cut.
local function about(first)
  local text = first and first:gsub("^#%s*", "") or ""
  local head, tail = text:match("^(.-)[%s;,(]*[Ll]ogs?: (.+)$")
  if tail and head ~= "" and not tail:gsub("%S+%.log[,.)]*", ""):find("%S") then return head end
  return text
end

rex.action{
  name = "jikko",
  title = "Jikko Queue",
  category = "Popups",
  run = function(ctx)
    local function fail(title, out)
      rex.ui.pick{ title = "Jikko", placeholder = "The jikko list failed", items = { { id = "none",
        title = title, subtitle = (out or ""):sub(1, 300):gsub("\n", " ⏎ "):gsub("\t", " → "), icon = "terminal" } } }
    end
    local r, err = host_exec(ctx, { "/bin/sh", "-c", jikko_list, "jikko", jikko_dir }, 10)
    if not r then return fail("jikko list did not run", tostring(err)) end
    if not r.ok then
      return fail("jikko list " .. (r.timed_out and "timed out" or "exited " .. tostring(r.code)), r.output)
    end
    local queued, open, failed, done = {}, { title = "Open in jikko" }, { title = "Failed" }, { title = "Done" }
    local seen, host, n = {}, nil, 0
    for line in (r.output or ""):gmatch("[^\n]+") do
      local f = {}
      for part in (line:gsub("\r$", "") .. "¦"):gmatch("(.-)¦") do f[#f + 1] = part end
      local kind, file, secs, last, first = f[1], f[2], f[3], f[4], f[5]
      if kind == "H" and file ~= "" then host = host or file end
      if kind == "Q" then
        n = n + 1
        queued[#queued + 1] = { id = tostring(n), title = "●  " .. file:gsub("%.%w+$", ""),
          subtitle = about(first), detail = last .. " lines · " .. ago(secs), icon = "terminal" }
      elseif kind == "D" then
        local name, rc = file:match("^(.-)%.%d+%-%d+%-%d+%.rc(%d+)%.txt$")
        name = name or file:match("^(.-)%.%d+%-%d+%-%d+%.taken$")
        if name and not seen[name] and not seen[last] then
          seen[name], seen[last] = true, true
          local g = not rc and open or rc == "0" and done or failed
          local mark = not rc and "◐  " or rc == "0" and "✓  " or "✗  "
          g[#g + 1] = { id = "log:" .. last, title = mark .. name, subtitle = about(first),
            detail = (g == failed and "exit " .. rc .. " · " or "") .. ago(secs), icon = "document" }
        end
      end
    end
    if not host then
      return fail(("jikko list gave no host line (code %s, %d bytes%s)"):format(tostring(r.code),
        #(r.output or ""), r.truncated and ", truncated" or ""), r.output)
    end
    if n == 0 then
      queued[1] = { id = "none", title = "Nothing waits for you", subtitle = "On " .. host, icon = "terminal" }
    end
    local pick = rex.ui.pick{ title = n > 0 and "Jikko · " .. n .. " waiting" or "Jikko",
      placeholder = "Search scripts; Enter reads one", items = divided{ queued, open, failed, done } }
    if not pick then return end
    pick = undivided(pick)
    if pick == "none" then return end
    local log = pick:match("^log:(.+)$")
    if log then
      return popup(ctx, "jikko", { "less", "-R", "+G", log }, { 0.1, 0.1, 0.8, 0.8 })
    end
    popup(ctx, "jikko", { "fish", "-c", "jikko " .. pick ..
      [[; set -l s $status; echo; read -l -n 1 -P "jikko exited $s, any key closes " _]] }, { 0.1, 0.1, 0.8, 0.8 })
  end,
}

local function gha_json(ctx, args)
  local argv = { "gha", "json" }
  for _, a in ipairs(args) do argv[#argv + 1] = a end
  local r, err = host_exec(ctx, argv, 25)
  if not r then error(err, 0) end
  if not r.ok then
    error(r.timed_out and "gha took over 25 s" or ((r.output or ""):match("[^\n]+") or "gha failed"), 0)
  end
  local v, derr = rex.json.decode(r.output)
  if v == nil then error(derr, 0) end
  return v
end

local marks = { success = "✓", failure = "✗", cancelled = "⊘", skipped = "–", timed_out = "✗",
  startup_failure = "✗" }

local function mark(status, conclusion)
  if status == "completed" then return marks[conclusion] or "?" end
  if status == "in_progress" then return "●" end
  return "○"
end

local function clip(s, n)
  if #s <= n then return s end
  return (s:sub(1, n - 1):gsub("[\192-\255][\128-\191]*$", "")) .. "…"
end

local function workflow_name(w)
  local list = w:match("^%S+ in %S+ for (.-) %- Update #%d+$")
  if not list then return clip(w, 40) end
  local seen, names = {}, {}
  for name in list:gmatch("[^,%s]+") do
    if not seen[name] then seen[name] = true; names[#names + 1] = name end
  end
  return clip("deps " .. table.concat(names, ", "), 40)
end

local function branch_name(b)
  local pr = b:match("^refs/pull/(%d+)/")
  return pr and "PR #" .. pr or clip(b, 24)
end

local function run_items(ctx)
  local items = {}
  for _, r in ipairs(gha_json(ctx, { "runs" })) do
    items[#items + 1] = {
      id = r.url,
      title = mark(r.status, r.conclusion) .. "  " .. r.repo:match("[^/]+$") .. " · " .. workflow_name(r.workflow or "workflow"),
      subtitle = branch_name(r.branch or "") .. string.format(" · #%d", r.run_number)
        .. ((r.event == "dynamic" or r.event == "push") and "" or " · " .. r.event),
      detail = r.age,
      icon = "terminal",
    }
  end
  return items
end

local function job_items(ctx, repo, run_id)
  local items = {}
  for _, j in ipairs(gha_json(ctx, { "jobs", repo, run_id })) do
    items[#items + 1] = { id = j.url, title = mark(j.status, j.conclusion) .. "  " .. clip(j.name, 48),
      detail = j.duration, icon = "terminal" }
    for i, s in ipairs(j.steps or {}) do
      items[#items + 1] = { id = j.url .. "#step:" .. i .. ":1",
        title = "      " .. mark(s.status, s.conclusion) .. "  " .. clip(s.name, 44), detail = s.duration, icon = "tag" }
    end
  end
  return items
end

local function pick_run(ctx)
  local items = run_items(ctx)
  if #items == 0 then
    items[1] = { id = "none", title = "No workflow runs", subtitle = "Nothing ran in the watched repos lately", icon = "terminal" }
  end
  local url = rex.ui.pick{ title = "GitHub Runs", placeholder = "Search runs", items = items }
  if url ~= "none" then return url end
end

local function open_url(url)
  rex.exec({ "/usr/bin/open", url }, { timeout = 5 })
end

rex.action{
  name = "github_runs",
  title = "GitHub Runs",
  category = "GitHub",
  run = function(ctx)
    local url = pick_run(ctx)
    if url then open_url(url) end
  end,
}

rex.action{
  name = "github_jobs",
  title = "GitHub Run Jobs",
  category = "GitHub",
  run = function(ctx)
    local url = pick_run(ctx)
    if not url then return end
    local repo, run_id = url:match("github%.com/([^/]+/[^/]+)/actions/runs/(%d+)")
    if not repo then return open_url(url) end
    local items = job_items(ctx, repo, run_id)
    local pick = rex.ui.pick{ title = repo .. " · run " .. run_id, placeholder = "Search jobs and steps", items = items }
    if pick then open_url(pick) end
  end,
}

local function find_block(label)
  local blocks = rex.session.list_blocks{}
  for _, b in ipairs(blocks and blocks.blocks or {}) do
    if b.label == label then return b end
  end
end

local function floating_in(window, block_id)
  for _, layer in ipairs(window.layers or {}) do
    if layer.kind ~= "tiled" then
      for _, b in ipairs(layer.blocks or {}) do
        if b.block_id == block_id then return true end
      end
    end
  end
  return false
end

rex.action{
  name = "scratch",
  title = "Scratch Shell",
  category = "Popups",
  run = function(ctx)
    local view = rex.session.view{}
    local window
    for _, w in ipairs(view.windows or {}) do
      if w.window_id == view.active_window_id then window = w end
    end
    local scratch = find_block("scratch")
    if not scratch then
      return popup(ctx, "scratch", nil)
    end
    if window and floating_in(window, scratch.block_id) then
      rex.session.detach_block{ block_id = scratch.block_id }
      return
    end
    if scratch.placement ~= "detached" then
      rex.session.detach_block{ block_id = scratch.block_id }
    end
    local anchor = ctx.block_id
    if not anchor or anchor == scratch.block_id then
      anchor = window and window.focused_block_id
    end
    local _, err = rex.session.move_block{
      block_id = scratch.block_id,
      anchor_block_id = anchor,
      direction = "vertical",
    }
    if err then error(err, 0) end
    rex.session.float_block{ block_id = scratch.block_id, bounds = { 0.05, 0.05, 0.9, 0.9 } }
    rex.session.focus_block{ block_id = scratch.block_id }
  end,
}

local backdrop = "zen-backdrop"

local function locate(view, block_id)
  for _, w in ipairs(view.windows or {}) do
    local tiled, backdrops, floating, found = {}, {}, false, false
    for _, layer in ipairs(w.layers or {}) do
      for _, b in ipairs(layer.blocks or {}) do
        if layer.kind == "tiled" then
          if b.label == backdrop then backdrops[#backdrops + 1] = b.block_id end
          tiled[#tiled + 1] = b.block_id
        end
        if b.block_id == block_id then
          found, floating = true, layer.kind ~= "tiled"
        end
      end
    end
    if found then return tiled, backdrops, floating end
  end
end

local function check(_, err)
  if err then error(err, 0) end
end

rex.action{
  name = "zen",
  title = "Zen Pane",
  category = "Panes",
  run = function(ctx)
    local tiled, backdrops, floating = locate(rex.session.view{}, ctx.block_id)
    if not tiled then return end
    if floating then
      check(rex.session.move_block{
        block_id = ctx.block_id,
        anchor_block_id = tiled[#tiled],
        direction = "horizontal",
      })
      for _, id in ipairs(backdrops) do rex.call("block.close", { session_id = ctx.session_id, block_id = id }) end
      rex.session.focus_block{ block_id = ctx.block_id }
      return
    end
    if #tiled == 1 then
      check(rex.session.new_split{
        anchor_id = ctx.block_id,
        direction = "horizontal",
        side = "after",
        layout = rex.layout.block{
          flavor = shell,
          label = backdrop,
          options = { command = { "/bin/sh", "-c", "trap exit TERM; while :; do sleep 3600; done" } },
        },
      })
    end
    check(rex.session.float_block{ block_id = ctx.block_id, bounds = { 0.27, 0.02, 0.45, 0.96 } })
    rex.session.focus_block{ block_id = ctx.block_id }
  end,
}

local tabs = {}

local function note(at, session_id)
  local view = at.api.session.view{ session_id = session_id }
  local t = tabs[session_id] or {}
  if view.active_window_id ~= t.cur then t.prev, t.cur = t.cur, view.active_window_id end
  tabs[session_id] = t
  return t, view
end

local function has(api, session_id)
  local list = api.call("session.list")
  for _, s in ipairs(list and list.sessions or {}) do
    if s.session_id == session_id then return true end
  end
  return false
end

local function where(ctx)
  if has(rex, ctx.session_id) then return { api = rex, client = ctx.client_id } end
  error("No server has this session", 0)
end

local function app_on(api)
  local me = api.call("server.whoami")
  local node = me and me.principal and me.principal.node
  local list = api.call("client.list")
  for _, c in ipairs(list and list.clients or {}) do
    if c.info and c.info.kind == "app" and c.principal and c.principal.node == node then return c.client_id end
  end
end

-- A queued session.select resolves on the client's own server. A remote jump
-- therefore asks the host to switch this app, and a local one uses the CLI.
local function jump(ctx, at, window_id, session_id)
  session_id = session_id or ctx.session_id
  if ctx.server then
    local api = rex.server(ctx.server)
    local client = app_on(api)
    if not client then error("No Rex app of this machine is attached to " .. ctx.server, 0) end
    return check(api.call("client.perform", { client_id = client, action = "session.select",
      session_id = session_id, args = { session_id = session_id, window_id = window_id } }))
  end
  local argv = { home .. "/.local/bin/rex", "-C", ctx.client_id, "do", "session.select",
    "session_id=" .. session_id }
  if window_id then argv[#argv + 1] = "window_id=" .. window_id end
  rex.exec(argv, { timeout = 5 })
end

rex.action{
  name = "tab",
  title = "Switch Tab",
  category = "Tabs",
  run = function(ctx, args)
    if not (args and args.action) then return end
    local at = where(ctx)
    local _, view = note(at, ctx.session_id)
    if args.index then
      -- client.tab.goto counts in another session after a switch, so the
      -- window is picked from this session's own list.
      local w = (view.windows or {})[args.index]
      if w then jump(ctx, at, w.window_id) end
      return
    end
    rex.client.queue(args.action)
  end,
}

rex.action{
  name = "last_tab",
  title = "Last Tab",
  category = "Tabs",
  run = function(ctx)
    local at = where(ctx)
    local t, view = note(at, ctx.session_id)
    for _, w in ipairs(view.windows or {}) do
      if w.window_id == t.prev then
        return jump(ctx, at, t.prev)
      end
    end
  end,
}

local group = { error = 0, blocked = 0, done = 1, working = 2, idle = 3 }

local function seconds_ago(ts)
  local y, mo, d, h, mi, s, tz = (ts or ""):match("^(%d+)-(%d+)-(%d+)T(%d+):(%d+):(%d+)[%.%d]*(.*)$")
  if not y then return 0 end
  local now = os.time()
  local localoff = os.difftime(now, os.time(os.date("!*t", now)))
  local off = 0
  local sign, oh, om = tz:match("^([+-])(%d+):(%d+)$")
  if sign then off = (sign == "-" and -1 or 1) * (tonumber(oh) * 3600 + tonumber(om) * 60) end
  local t = os.time{ year = tonumber(y), month = tonumber(mo), day = tonumber(d),
    hour = tonumber(h), min = tonumber(mi), sec = tonumber(s) }
  return now - (t + localoff - off)
end

local function since(ago)
  if ago < 60 then return "now" end
  if ago < 3600 then return math.floor(ago / 60) .. "m" end
  if ago < 86400 then return math.floor(ago / 3600) .. "h" end
  return math.floor(ago / 86400) .. "d"
end

local function activity(api, session_ids)
  local found = {}
  local function keep(id, state, ago)
    local g, a = group[state] or 3, found[id]
    if not a or g < a.g or (g == a.g and ago < a.ago) then found[id] = { g = g, ago = ago, state = state } end
  end
  for _, sid in ipairs(session_ids) do
    api.call("session.attach", { session_id = sid })
    local blocks = api.call("session.list_blocks", { session_id = sid })
    for _, b in ipairs(blocks and blocks.blocks or {}) do
      local r = api.block.call(terminal, "program_status", { session_id = sid, block_id = b.block_id })
      for _, rec in ipairs(r and r.records or {}) do
        local ago = seconds_ago(rec.updated_at)
        keep(sid, rec.state, ago)
        if b.window_id then keep(b.window_id, rec.state, ago) end
      end
    end
  end
  return found
end

local function status(a, current)
  local text
  if a and a.g < 2 then
    text = a.state .. " " .. since(a.ago)
  elseif a and a.g == 2 then
    text = "working"
  end
  if current then text = text and text .. " · current" or "current" end
  return text
end

local function by_activity(rows)
  table.sort(rows, function(x, y)
    if x.first ~= y.first then return x.first end
    local gx, gy = x.a and x.a.g or 3, y.a and y.a.g or 3
    if gx ~= gy then return gx < gy end
    if gx < 2 and x.a.ago ~= y.a.ago then return x.a.ago < y.a.ago end
    return x.order < y.order
  end)
end

-- Rex keeps "done" until the program replaces it, so it stops counting as
-- active after half an hour.
local done_fades = 1800
local seat_marks = { error = "●", blocked = "●", done = "✓", working = "◐" }

local function is_active(a)
  return a ~= nil and (a.g == 0 or a.g == 2 or (a.g == 1 and a.ago < done_fades))
end

-- pane_activity and session_items have no UI. A laptop calls them on the host
-- that owns the sessions: one call over the network instead of one per pane.
rex.action{
  name = "pane_activity",
  title = "Pane Activity",
  category = "Tabs",
  run = function(_, args)
    return activity(rex, args.ids or {})
  end,
}

rex.action{
  name = "windows",
  title = "Windows",
  category = "Tabs",
  run = function(ctx)
    local at = where(ctx)
    local _, view = note(at, ctx.session_id)
    local act
    if ctx.server then
      local r = at.api.call("client.action", { action = "pane_activity", args = { ids = { ctx.session_id } } })
      act = r and r.result
    end
    act = act or activity(at.api, { ctx.session_id })
    local rows = {}
    for i, w in ipairs(view.windows or {}) do
      rows[#rows + 1] = { w = w, i = i, a = act[w.window_id], order = i, first = false }
    end
    by_activity(rows)
    local groups = { { title = "Needs you" }, { title = "Done" }, { title = "Working" }, { title = "Other tabs" } }
    for _, r in ipairs(rows) do
      local current = r.w.window_id == view.active_window_id
      local item = { id = r.w.window_id, title = r.i .. "  " .. (r.w.label or ""), icon = "terminal",
        detail = status(r.a, current) }
      local g = groups[4]
      if is_active(r.a) and not current then
        g = groups[r.a.g + 1]
        item.title = seat_marks[r.a.state] .. "  " .. item.title
      end
      g[#g + 1] = item
    end
    local pick = rex.ui.pick{
      title = view.label or "Tabs",
      placeholder = "Search or name a new tab",
      items = divided(groups),
      allow_other = true,
    }
    if pick == nil then return end
    if type(pick) == "table" then
      local name = pick.text:match("^%s*(.-)%s*$")
      if name == "" then return end
      return check(at.api.session.new_window{
        session_id = ctx.session_id,
        window_label = name,
        layout = rex.layout.block{ flavor = shell, options = { cwd = cwd_of(ctx, at.api) } },
      })
    end
    jump(ctx, at, undivided(pick))
  end,
}

local recent = {}

local function remember(session_id)
  for i = #recent, 1, -1 do
    if recent[i] == session_id then table.remove(recent, i) end
  end
  table.insert(recent, 1, session_id)
end

local function session_items(api, current, recent_ids)
  local list = api.call("session.list")
  local ids, rank = {}, {}
  for i, id in ipairs(recent_ids or {}) do rank[id] = i end
  for _, s in ipairs(list and list.sessions or {}) do ids[#ids + 1] = s.session_id end
  local act = activity(api, ids)
  local rows = {}
  for i, s in ipairs(list and list.sessions or {}) do
    rows[#rows + 1] = { s = s, a = act[s.session_id], first = s.session_id == current,
      order = rank[s.session_id] or 1000 + i }
  end
  by_activity(rows)
  local items, tabs, live = { title = "Sessions" }, { title = "Other tabs" }, {}
  for _, r in ipairs(rows) do
    local s = r.s
    local view = api.call("session.view", { session_id = s.session_id })
    local names = {}
    for _, w in ipairs(view and view.windows or {}) do
      names[#names + 1] = w.label
      local a = act[w.window_id]
      local tab = { id = s.session_id .. "|" .. w.window_id, title = s.label .. " › " .. (w.label or ""),
        detail = status(a, false), icon = "tag" }
      if is_active(a) and not (r.first and w.window_id == view.active_window_id) then
        tab.title = seat_marks[a.state] .. "  " .. tab.title
        live[#live + 1] = { tab = tab, a = a, first = false, order = #live + 1 }
      else
        tabs[#tabs + 1] = tab
      end
    end
    items[#items + 1] = { id = s.session_id, title = s.label, subtitle = table.concat(names, " · "),
      detail = status(r.a, r.first), icon = "terminal" }
  end
  by_activity(live)
  local groups = { { title = "Needs you" }, { title = "Done" }, { title = "Working" }, items, tabs }
  for _, l in ipairs(live) do
    local g = groups[l.a.g + 1]
    g[#g + 1] = l.tab
  end
  local all = divided(groups)
  while #all > 2000 do table.remove(all) end
  return all
end

rex.action{
  name = "session_items",
  title = "Session Items",
  category = "Sessions",
  run = function(_, args)
    return { items = session_items(rex, args.current, args.recent) }
  end,
}

rex.action{
  name = "sessions",
  title = "Sessions",
  category = "Sessions",
  run = function(ctx)
    local items
    if ctx.server then
      local r, err = rex.server(ctx.server).call("client.action", { action = "session_items",
        args = { current = ctx.session_id, recent = recent } })
      if not r then error(err, 0) end
      items = r.result and r.result.items or {}
    else
      items = session_items(rex, ctx.session_id, recent)
    end
    local pick = rex.ui.pick{ title = "Sessions", placeholder = "Search sessions or tabs", items = items }
    if pick == nil then return end
    local session_id, window_id = undivided(pick):match("^([^|]+)|?(.*)$")
    window_id = window_id ~= "" and window_id or nil
    remember(session_id)
    jump(ctx, nil, window_id, session_id)
  end,
}

local function fish_quote(s)
  return "'" .. (s:gsub("\\", "\\\\"):gsub("'", "\\'")) .. "'"
end

rex.action{
  name = "sd",
  title = "Search Directories",
  category = "Navigation",
  run = function(ctx)
    local items, seen = {}, {}
    local function add(path)
      if seen[path] or path == home or #items >= 2000 then return end
      seen[path] = true
      local rel = path:sub(1, #home + 1) == home .. "/" and "~/" .. path:sub(#home + 2) or path
      items[#items + 1] = { id = path, title = rel, icon = "folder" }
    end
    for _, path in ipairs(run_lines({ "/opt/homebrew/bin/zoxide", "query", "-l" })) do add(path) end
    for _, root in ipairs({ home .. "/Development", home .. "/Server" }) do
      for _, path in ipairs(run_lines({ "/usr/bin/find", root, "-mindepth", "1", "-maxdepth", "2",
        "-type", "d", "-not", "-name", ".*" })) do
        add(path)
      end
    end
    local dir = rex.ui.pick{ title = "Directories", placeholder = "Search directories", items = items }
    if dir == nil then return end
    local p = rex.block.call(terminal, "process", { block_id = ctx.block_id })
    if p and p.foreground and p.foreground.name == "fish" then
      return type_into(ctx, "cd " .. fish_quote(dir) .. "\r")
    end
    check(rex.session.new_window{
      session_id = ctx.session_id,
      window_label = dir:match("([^/]+)$"),
      layout = rex.layout.block{ flavor = shell, options = { cwd = dir } },
    })
  end,
}
