# Updating the web app

Live site: **https://nigerian.mushaf.markazumaza.com**

## Every update (on this PC)

After changing the app, run these from the project folder:

```bash
cd /home/uzi/Syncthing/PrivateUz/Flutter/nigerian_mushaf_app
flutter build web --wasm --release
rsync -avz --delete --chmod=D755,F644 build/web/ hetz:/srv/mushaf/
```

1. `flutter build web --wasm --release` rebuilds the web app into `build/web/`.
2. `rsync …` uploads it to the server (`hetz` is the SSH shortcut in `~/.ssh/config`: user `m-saleem`, port 7777). Only changed files are sent; `--delete` removes files that are no longer in the build.

Nothing needs restarting on the server — the new version is live as soon as rsync finishes. People just reload the page.

## Optional: test locally before uploading

```bash
flutter build web --wasm --release
cd build/web && python3 -c "
import http.server
class H(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header('Cross-Origin-Opener-Policy', 'same-origin')
        self.send_header('Cross-Origin-Embedder-Policy', 'credentialless')
        super().end_headers()
H.extensions_map['.wasm'] = 'application/wasm'
http.server.ThreadingHTTPServer(('127.0.0.1', 8090), H).serve_forever()
"
```
Open http://localhost:8090, check it, press Ctrl+C, then run the `rsync` line above.

## If someone still sees the old version

- Desktop: hard refresh with **Ctrl+Shift+R** (⌘+Shift+R on Mac).
- Phone: close the tab and open the link again.
- Installed as an app: close it fully and reopen.

## Check that it worked

Open the site → F12 → **Console** → type `crossOriginIsolated` → it should print `true`.

## If something goes wrong

| Problem | Fix |
|---|---|
| `ssh: connect … port 22: Connection timed out` | Use `hetz:` (port 7777), not `m-saleem@46.62.200.109:`. |
| Site shows **403 Forbidden** | Files aren't readable — rerun the rsync line (it includes `--chmod=D755,F644`). |
| Site doesn't load at all | On the server: `systemctl --user status nginx.service --no-pager` and `podman exec nginx nginx -t`. |
| Certificate expired / browser warning | On the server: `systemctl --user start certbot-renew.service`, then `podman exec nginx nginx -s reload`. |

Full server setup details: [deploy-web.md](deploy-web.md).
