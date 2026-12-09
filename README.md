# cfvideo: videos from a URL template for Quarto

A Quarto extension that embeds videos hosted elsewhere (for example on a
Cloudflare Worker) by short id. You write

```markdown
{{< cfvideo production-function-linear title="Linear production function" >}}
```

and the page gets a `<video>` whose source is built from a URL template in
`_quarto.yml`, with `preload="none"` (no bytes load until the reader presses
play), a poster, and a download link. HTML output only; other formats get a
plain link to the video.

## Install

```bash
quarto add boyko/quarto-cfvideo@v1.1.0
```

This copies the extension into `_extensions/cfvideo/`; commit that folder. To
upgrade, run the command again with a newer tag.

## Configure

In `_quarto.yml` (or a page's front matter):

```yaml
filters:
  - cfvideo
videos-url: "https://manim-videos.example.workers.dev/videos/labour/{id}-bg.mp4"
```

| Setting | Default | Meaning |
| --- | --- | --- |
| `videos-url` | required | URL template; `{id}` is replaced by the video id (folders allowed, e.g. `ts/kpss-numerator`). Without `{id}` it is a prefix: `<prefix>/<id>.mp4`. |
| `videos-poster-dir` | `posters` | Project folder with posters named `<id>.jpg`. List it under `project: resources:` so Quarto copies it. |
| `videos-poster-default` | built-in | Project file used when a video has no poster of its own; `none` for no poster. Without it, a built-in dark frame with a play button is used. |

## Use

```markdown
{{< cfvideo <id> >}}
{{< cfvideo <id> title="..." caption="..." poster="..." loop="true" id="..." >}}

![Caption](<id>.mp4)
![Caption](<id>.mp4){#fig-name}
```

- The shortcode on its own line makes a `<figure>` with the video, a download
  link and the caption; inside a sentence it makes a bare `<video>`.
- Image syntax with a `.mp4` or `.webm` file works too. With `{#fig-...}`,
  Quarto numbers the figure and `@fig-...` references work.
- Full URLs (`https://...`) and site paths (`/...`) are used as they are.

`example.qmd` shows each form: `quarto render example.qmd`.
