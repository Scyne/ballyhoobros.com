# ballyhoobros.com

Static hosting for ballyhoobros.com on GitHub Pages. This repo does two jobs only:

## 1. Root redirect to the Roustabouts Society (BigNerve)

`/` is `index.html`, a page that loads and immediately redirects the browser to:

    https://bignerve.com/shwood/discussion-forums/roustabouts/signup

That is the same destination ballyhoobros.com 301-redirects to today
(verified 2026-11-27). It uses a meta refresh (0 seconds) plus
`window.location.replace(...)`, with a clickable fallback link.
GitHub Pages cannot issue a true server-side 301; this is a client-side
redirect. For a true 301 on `/` only, put Cloudflare in front (see below).

The BigNerve forum itself is NOT hosted or replicated here.

## 2. The Ballyhoo Explorer update file

`/archive/manifest.json` is the file The Ballyhoo Explorer fetches at
every launch:

    https://ballyhoobros.com/archive/manifest.json

Hardcoded as MANIFEST_URL in src/config/remoteManifest.ts in
Scyne/ballyhoo_archive. An empty `entries: {}` is always safe: the app
silently falls back to its built-in URLs. To move a video later, add an
entry per media id (allowed fields: videoUrl, playlistUrl, externalUrl,
medium, title, creator, dateDisplay, description, shwoodsNotes,
buttonText) — URLs must be https and on *.ballyhoobros.com or another
CSP-whitelisted host. A top-level `notice: { "message": "...", "url":
"https://ballyhoobros.com/update" }` shows a dismissible update banner.

GitHub Pages serves .json as application/json and sends
`Access-Control-Allow-Origin: *`, which is what the app requires
(random localhost port origin, so the wildcard is mandatory).

`/update/` currently redirects to the Roustabouts Society as well, so
a manifest `notice` link never 404s.

## DNS (when ready to go live)

Point ballyhoobros.com at GitHub Pages, replacing the current forwarding:

- Apex A records: 185.199.108.153, 185.199.109.153, 185.199.110.153, 185.199.111.153
- Apex AAAA records (optional): 2606:50c0:8000::153, 2606:50c0:8001::153, 2606:50c0:8002::153, 2606:50c0:8003::153
- The `CNAME` file in this repo already contains `ballyhoobros.com`.
- Enable "Enforce HTTPS" in the repo's Pages settings once the cert issues.
- media.ballyhoobros.com is a separate record/host (BigNerve video hosting) and is NOT served by this repo.

## Optional: true 301 for / only (Cloudflare in front)

Cloudflare Single Redirect Rule: if URI Path equals `/`, redirect 301 to
https://bignerve.com/shwood/discussion-forums/roustabouts/signup
All other paths (especially /archive/manifest.json) pass through untouched.
