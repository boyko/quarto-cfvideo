-- {{< cfvideo production-function-linear title="..." caption="..." poster="..." loop="true" >}}
local script_dir = PANDOC_SCRIPT_FILE:match("^(.*)[/\\]") or "."
local H = dofile(script_dir .. "/cfvideo-html.lua")

return {
  ["cfvideo"] = function(args, kwargs, meta, raw_args, context)
    if #args < 1 then
      quarto.log.warning("cfvideo: missing video id")
      return pandoc.Null()
    end
    local ref = pandoc.utils.stringify(args[1])
    local id = H.video_id(ref)
    local template = H.meta_string(meta, H.URL_KEY, nil)
    if not template then
      quarto.log.error("cfvideo: set `" .. H.URL_KEY .. "` in _quarto.yml")
      return pandoc.Null()
    end
    local url = H.video_url(template, ref)
    local function kw(k)
      local v = kwargs[k] and pandoc.utils.stringify(kwargs[k]) or ""
      if v == "" then return nil end
      return v
    end
    local title, caption = kw("title"), kw("caption")

    if not quarto.doc.is_format("html") then
      local label = title or caption or id
      return pandoc.Link({ pandoc.Str(label) }, url)
    end

    local raw = H.html({
      id = kw("id"),
      url = url,
      poster = H.poster_url(meta, id, kw("poster")),
      title = title,
      caption = caption,
      loop = kw("loop") == "true",
      inline = context ~= "block",
    })
    if context == "block" then return pandoc.RawBlock("html", raw) end
    return pandoc.RawInline("html", raw)
  end
}
