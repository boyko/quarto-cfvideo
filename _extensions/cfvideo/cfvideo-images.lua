-- Turns ![Caption](clip.mp4){#fig-id} into the same <video> markup.
local script_dir = PANDOC_SCRIPT_FILE:match("^(.*)[/\\]") or "."
local H = dofile(script_dir .. "/cfvideo-html.lua")

local template, doc_meta
function Meta(meta)
  template = H.meta_string(meta, H.URL_KEY, nil)
  doc_meta = meta
end

local function lone_video_image(blocks)
  if #blocks ~= 1 then return nil end
  local b = blocks[1]
  if b.t ~= "Plain" and b.t ~= "Para" then return nil end
  if #b.content ~= 1 or b.content[1].t ~= "Image" then return nil end
  local img = b.content[1]
  if not H.is_video(img.src) then return nil end
  return img
end

local function render(img, caption_inlines)
  if not quarto.doc.is_format("html") or not template then return nil end
  local url = H.video_url(template, img.src)
  local caption = pandoc.utils.stringify(caption_inlines or img.caption)
  return pandoc.RawBlock("html", H.html({
    id = img.identifier,
    url = url,
    poster = H.poster_url(doc_meta, H.video_id(img.src), img.attributes["poster"]),
    title = img.attributes["title"] or caption,
    caption = caption,
    loop = img.attributes["loop"] == "true",
  }))
end

-- Images inside Quarto cross-referenced figures ({#fig-...}) are rendered by
-- Quarto itself, so only rewrite the URL and add playback attributes here.
function Image(img)
  if not template or not quarto.doc.is_format("html") or not H.is_video(img.src) then return nil end
  -- Poster first: its name comes from the id, not from the rewritten URL.
  if img.attributes["poster"] == nil then
    img.attributes["poster"] = H.poster_url(doc_meta, H.video_id(img.src), nil)
  end
  if img.attributes["preload"] == nil then img.attributes["preload"] = "none" end
  img.src = H.video_url(template, img.src)
  return img
end

-- Pandoc >= 3 wraps a lone image in a Figure; older parsers give a Para.
function Figure(fig)
  local img = lone_video_image(fig.content)
  if not img then return nil end
  return render(img, fig.caption.long and pandoc.utils.blocks_to_inlines(fig.caption.long) or img.caption)
end

function Para(p)
  if #p.content == 1 and p.content[1].t == "Image" and H.is_video(p.content[1].src) then
    return render(p.content[1])
  end
end

return { { Meta = Meta }, { Image = Image }, { Figure = Figure, Para = Para } }
