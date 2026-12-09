-- Shared helpers: one place that writes the <video> markup.
local M = {}

local function esc(s)
  return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;"))
end
M.esc = esc

function M.meta_string(meta, key, default)
  local v = meta[key]
  if v == nil then return default end
  local s = pandoc.utils.stringify(v)
  if s == "" then return default end
  return s
end

-- Video id = the reference without a .mp4/.webm extension. Folders are kept,
-- so "ts/kpss-numerator" resolves to <template with id "ts/kpss-numerator">.
function M.video_id(ref)
  local name = ref:gsub("[?#].*$", ""):gsub("^%./", ""):gsub("^/+", "")
  return (name:gsub("%.[Mm][Pp]4$", ""):gsub("%.[Ww][Ee][Bb][Mm]$", ""))
end

-- Absolute URLs ("https://..." or "/...") are kept. Anything else is a video id
-- put into the `videos-url` template from _quarto.yml, e.g.
--   videos-url: "https://<worker>.workers.dev/videos/labour/{id}-bg.mp4"
-- A template without {id} is treated as a prefix: <prefix>/<id>.mp4.
function M.video_url(template, ref)
  if ref:match("^https?://") or ref:sub(1, 1) == "/" then return ref end
  local id = M.video_id(ref)
  if template:find("{id}", 1, true) then
    return (template:gsub("{id}", function() return id end))
  end
  return (template:gsub("/+$", "")) .. "/" .. id .. ".mp4"
end

M.URL_KEY = "videos-url"

function M.is_video(src)
  local s = src:lower():gsub("[?#].*$", "")
  return s:match("%.mp4$") ~= nil or s:match("%.webm$") ~= nil
end

local function project_file_exists(rel)
  local root = (quarto and quarto.project and quarto.project.directory) or "."
  local f = io.open(root .. "/" .. rel, "r")
  if not f then return false end
  f:close()
  return true
end

-- Built-in generic poster (dark frame with a play button), used when a video
-- has no poster of its own and the project sets no `videos-poster-default`.
local BUILTIN_POSTER = "data:image/svg+xml,"
  .. "%3Csvg xmlns='http://www.w3.org/2000/svg' width='1280' height='720' viewBox='0 0 1280 720'%3E"
  .. "%3Crect width='1280' height='720' fill='%231f2430'/%3E"
  .. "%3Ccircle cx='640' cy='360' r='96' fill='none' stroke='%23e8e8e8' stroke-width='10'/%3E"
  .. "%3Cpath d='M612 304 L612 416 L708 360 Z' fill='%23e8e8e8'/%3E%3C/svg%3E"

-- Quarto rewrites path-like project settings relative to the current page
-- ("posters" becomes "../posters" in a subfolder); undo that to get a
-- project-relative path.
local function project_rel(path)
  local prev
  repeat
    prev = path
    path = path:gsub("^%./", ""):gsub("^%.%./", "")
  until path == prev
  return path
end

-- Poster for a video, as a path relative to the current page:
--   1. poster="..." given explicitly (used as is),
--   2. <videos-poster-dir>/<id>.jpg if that file exists in the project,
--   3. the project's generic poster `videos-poster-default`, if that file exists,
--   4. the built-in generic poster (`videos-poster-default: none` turns it off).
function M.poster_url(meta, id, explicit)
  if explicit and explicit ~= "" then return explicit end
  local offset = (quarto and quarto.project and quarto.project.offset) or "."
  if offset == "" then offset = "." end
  local dir = project_rel(M.meta_string(meta, "videos-poster-dir", "posters"))
  local own = dir .. "/" .. id .. ".jpg"
  if project_file_exists(own) then return offset .. "/" .. own end
  local generic = M.meta_string(meta, "videos-poster-default", nil)
  if generic == "none" then return nil end
  if generic then
    generic = project_rel(generic)
    if project_file_exists(generic) then return offset .. "/" .. generic end
    quarto.log.warning("cfvideo: videos-poster-default file not found: " .. generic)
  end
  return BUILTIN_POSTER
end

-- opts: url, poster, title, caption, loop, id
function M.html(opts)
  local attrs = { 'controls', 'playsinline', 'preload="none"', 'style="width:100%;height:auto"' }
  if opts.loop then table.insert(attrs, 'loop') end
  if opts.poster then table.insert(attrs, 'poster="' .. esc(opts.poster) .. '"') end
  if opts.title and opts.title ~= "" then table.insert(attrs, 'aria-label="' .. esc(opts.title) .. '"') end
  local mime = opts.url:lower():match("%.webm") and "video/webm" or "video/mp4"
  if opts.inline then
    return '<video ' .. table.concat(attrs, " ") .. '><source src="' .. esc(opts.url) .. '" type="' .. mime .. '"></video>'
  end
  local out = {}
  table.insert(out, '<figure class="cfvideo"' .. (opts.id and opts.id ~= "" and (' id="' .. esc(opts.id) .. '"') or "") .. '>')
  table.insert(out, '<video ' .. table.concat(attrs, " ") .. '>')
  table.insert(out, '<source src="' .. esc(opts.url) .. '" type="' .. mime .. '">')
  table.insert(out, '<a href="' .. esc(opts.url) .. '">Download the video</a>')
  table.insert(out, '</video>')
  if opts.caption and opts.caption ~= "" then
    table.insert(out, '<figcaption>' .. esc(opts.caption) .. '</figcaption>')
  end
  table.insert(out, '</figure>')
  return table.concat(out, "\n")
end

return M
