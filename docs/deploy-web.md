# Putting the web (WASM) build online

## The pieces

```
This PC                         Hetzner server                       Visitors
flutter build web --wasm   →    /var/www/mushaf  (files)
rsync upload                    nginx serves them over HTTPS    →    browser
```

- **This PC** builds the app and uploads the `build/web` folder.
- **The server** runs nginx, which hands those files to browsers.
- **A domain** (e.g. `mushaf.yourdomain.com`) points at the server.

## Do I need a domain? What is an "A record"?

DNS is the internet's phone book. An **A record** is one entry in it: "this name lives at this IPv4 address", e.g. `mushaf.yourdomain.com → 203.0.113.10`. (`AAAA` is the same for IPv6.) You add it in the control panel of whoever sold you the domain, or in Hetzner's DNS console.

You want a domain because:
- free HTTPS certificates (Let's Encrypt) are only issued for names, not bare IPs;
- browsers only enable Flutter's fast multi-threaded renderer and "Install app" over HTTPS.

Without one, `http://your-ip` still works, but slower and marked "Not secure". A free subdomain from duckdns.org is fine.

GitHub Pages would also work (it's just static files), but it can't send the two headers below, so the app would run single-threaded.

## Test locally first (on this PC)

Hot reload (debug, slower):
```bash
flutter run -d chrome --wasm
```

Realistic speed:
```bash
flutter run -d chrome --wasm --release
```

Exactly what gets uploaded, served with the same headers as the server:
```bash
flutter build web --wasm
cd build/web && python3 -c "
import http.server
class H(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header('Cross-Origin-Opener-Policy', 'same-origin')
        self.send_header('Cross-Origin-Embedder-Policy', 'credentialless')
        super().end_headers()
H.extensions_map['.wasm'] = 'application/wasm'
http.server.ThreadingHTTPServer(('127.0.0.1', 8080), H).serve_forever()
"
```
Open http://localhost:8080 (Ctrl+C stops it).

Check it is really WASM: F12 → **Network** → reload → you should see `main.dart.wasm` and `skwasm.wasm` (not `main.dart.js`). In the **Console**, `crossOriginIsolated` should print `true`.

Browsers: Chrome/Edge 119+, Firefox 120+, Safari 18.2+. Older ones fall back to JavaScript automatically.

## DNS on Cloudflare

Cloudflare → your domain → **DNS → Records → Add record**:

| Type | Name | IPv4 address | Proxy status | TTL |
|---|---|---|---|---|
| `A` | `mushaf` (gives `mushaf.yourdomain.com`) | your Hetzner server's IPv4 | **DNS only** (grey cloud) at first | Auto |

If the server has IPv6, also add an `AAAA` record with the same name and the IPv6 address.

Keep it **DNS only** until certbot (step 4 below) has issued the certificate. Then, optionally, turn the orange cloud on and set **SSL/TLS → Overview → Full (strict)**. Do **not** use "Flexible", which causes redirect loops. If you proxy, turn **Rocket Loader** off (Speed → Optimization): it rewrites scripts and can break Flutter's loader.

Check the record: `dig +short mushaf.yourdomain.com` should print the server IP (it can take a few minutes).

## Server setup with nginx (on the Hetzner server)

### 1. Make sure nginx knows `.wasm`
```bash
grep wasm /etc/nginx/mime.types
```
If nothing prints, add this inside the `types { … }` block of `/etc/nginx/mime.types`:
```
    application/wasm  wasm;
```

### 2. Site config: `/etc/nginx/sites-available/mushaf`
```nginx
server {
    listen 80;
    server_name mushaf.yourdomain.com;

    root /var/www/mushaf;
    index index.html;

    # Needed for Flutter's fast multi-threaded WASM renderer
    add_header Cross-Origin-Opener-Policy same-origin always;
    add_header Cross-Origin-Embedder-Policy credentialless always;

    # Compress text, JS, WASM and the page-data chunks
    gzip on;
    gzip_types text/css application/javascript application/json application/wasm application/octet-stream;
    gzip_min_length 1024;

    location / {
        try_files $uri $uri/ /index.html;
    }

    # Always fetch a fresh index.html so updates show up straight away
    location = /index.html {
        add_header Cache-Control "no-cache" always;
        add_header Cross-Origin-Opener-Policy same-origin always;
        add_header Cross-Origin-Embedder-Policy credentialless always;
    }
}
```
The headers are repeated in `location = /index.html` on purpose: in nginx, any `add_header` inside a `location` replaces the outer ones instead of adding to them.

`credentialless` (rather than `require-corp`) lets the fallback fonts Flutter loads from Google still work.

### 3. Enable it
```bash
sudo mkdir -p /var/www/mushaf
sudo ln -s /etc/nginx/sites-available/mushaf /etc/nginx/sites-enabled/
sudo nginx -t && sudo systemctl reload nginx
```
Other sites on the same nginx keep working; this block only answers for `mushaf.yourdomain.com`.

### 4. HTTPS (after the A record points at the server)
```bash
sudo apt install -y certbot python3-certbot-nginx
sudo certbot --nginx -d mushaf.yourdomain.com
```
Certbot adds HTTPS to the config and renews the certificate automatically.

## Deploying an update (from this PC)
```bash
flutter build web --wasm
rsync -avz --delete build/web/ root@YOUR_SERVER_IP:/var/www/mushaf/
```
To serve under a sub-path instead (e.g. `/mushaf/`), build with `--base-href /mushaf/`.

## Check it on the live site
F12 → Console → `crossOriginIsolated` should print `true`.

## This server's actual setup (podman), as configured Dec 2026

The Hetzner server does not use a system nginx. Public ports 80/443 are redirected (iptables/nft) to 8080/8443, where a **rootless podman** nginx container owned by `m-saleem` listens. It is managed by a quadlet:

| Server path | In the container | What |
|---|---|---|
| `~/.config/containers/systemd/nginx/nginx.container` | — | quadlet ("recipe") for the nginx container |
| `/home/m-saleem/nginx-proxy/` | `/etc/nginx/conf.d/` | site configs (`app.conf` = markazumaza.com, `mushaf.conf` = this app) |
| `/home/m-saleem/certbot/certs/` | `/etc/letsencrypt/` | Let's Encrypt certificates |
| `/srv/mushaf/` | `/usr/share/nginx/mushaf/` | the Flutter web build |

Certificates come from the `certbot/dns-cloudflare` container (DNS challenge via the Cloudflare API key in `~/.secrets/certbot/cloudflare.ini`), renewed by the user timer `certbot-renew.timer`.

Deploy an update from the PC:
```bash
flutter build web --wasm --release
rsync -avz --delete --chmod=D755,F644 build/web/ hetz:/srv/mushaf/   # "hetz" = ~/.ssh/config entry (SSH on port 7777)
```
