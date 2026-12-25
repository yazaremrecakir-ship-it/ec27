# -*- coding: utf-8 -*-
"""
EC Gameplay Studio  v0.1  (FLMarkt by EmreCakir)
A small local app that manages the EC27 Gameplay Suite: presets, every gameplay / referee
parameter with an info window, language, realism switch. No dependencies (Python stdlib only).
It runs a tiny web server on 127.0.0.1 and opens the window in Edge/Chrome "app mode".

Nothing of the game is touched except EC27's own files:
    <Sider>\\modules\\ec27_Profiles.ini  and  <Sider>\\modules\\ec27_Settings.ini
Before the first write of a session both are copied to <Sider>\\EC27_Backup\\studio_<time>\\modules.
"""
# pythonw guard: no console -> stdout/stderr are None
import os as _os, sys as _sys
for _n in ("stdout","stderr"):
    if getattr(_sys,_n) is None: setattr(_sys,_n,open(_os.devnull,"w"))
import os, sys, re, json, time, shutil, threading, secrets, subprocess, webbrowser, datetime
from http.server import ThreadingHTTPServer, BaseHTTPRequestHandler

VERSION = "1.0"
APP = "EC Gameplay Studio"
GP_KEYS = ["e1", "e11", "e12", "e2", "e6", "e7", "e8", "e9", "e10", "e13", "e21", "e3", "e4", "e5",
           "e22", "e23", "e14", "e15", "e16", "e17", "e18", "e19"]
ADV_KEYS = ["DfTackleAccuracy", "DfAggression", "ObSupportDistance", "DfSurround", "ObDribbleFocus", "ObSkillUseRate"]
REF_KEYS = ["mode", "foul_thresh", "yellow_prob", "red_prob", "foul_severity", "h40", "a40", "h60", "a60", "drunk_interval"]
REF_MODES = ["AUTO", "REALISTIC", "RUTHLESS", "BLIND", "HOME_BIAS", "AWAY_BIAS", "TIPSY", "DRUNK", "CUSTOM"]
LANGS = ["tr", "en", "es", "ru"]
NAME_RE = re.compile(r"^[^\[\]\r\n=;#]{1,40}$")

def res_dir():
    return getattr(sys, "_MEIPASS", os.path.dirname(os.path.abspath(__file__)))

def web_dir():
    return os.path.join(res_dir(), "web")

def cfg_path():
    base = os.environ.get("APPDATA") or os.path.expanduser("~")
    d = os.path.join(base, "ECGameplayStudio")
    os.makedirs(d, exist_ok=True)
    return os.path.join(d, "studio_config.json")

# ------------------------------------------------------------------ text io
def read_text(path):
    raw = open(path, "rb").read()
    bom = raw.startswith(b"\xef\xbb\xbf")
    if bom: raw = raw[3:]
    try: txt = raw.decode("utf-8")
    except UnicodeDecodeError: txt = raw.decode("cp1254", "replace")
    crlf = "\r\n" in txt
    return txt.replace("\r\n", "\n").replace("\r", "\n"), bom, crlf

def write_text(path, txt, bom=False, crlf=True):
    if crlf: txt = txt.replace("\n", "\r\n")
    data = txt.encode("utf-8")
    if bom: data = b"\xef\xbb\xbf" + data
    tmp = path + ".tmp"
    open(tmp, "wb").write(data)
    os.replace(tmp, path)

# ------------------------------------------------------------------ studio
class Studio:
    def __init__(self):
        self.lock = threading.Lock()
        self.cfg = {"folder": "", "ui_lang": "tr"}
        try: self.cfg.update(json.load(open(cfg_path(), encoding="utf-8")))
        except Exception: pass
        if not self.cfg.get("folder") or not self.valid(self.cfg["folder"]):
            f = self.find_sider()
            if f: self.cfg["folder"] = f
        self.backed_up = False
        self.last_ping = 0.0

    def save_cfg(self):
        try: json.dump(self.cfg, open(cfg_path(), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
        except Exception: pass

    # ---- folder
    @staticmethod
    def valid(p):
        return bool(p) and os.path.isfile(os.path.join(p, "sider.ini")) and os.path.isdir(os.path.join(p, "modules"))

    def find_sider(self):
        cands = []
        here = os.path.dirname(os.path.abspath(sys.argv[0] if sys.argv and sys.argv[0] else __file__))
        cands += [here, os.path.dirname(here), os.path.join(here, "SiderAddons"), os.path.join(os.path.dirname(here), "SiderAddons")]
        for d in "CDEFGHIJKLMNOPQRSTUVWXYZ":
            root = d + ":\\"
            if not os.path.isdir(root): continue
            for sub in ("", "SP Football Life 2027", "Football Life 2027", "FL27", "PES 2021", "Games"):
                cands.append(os.path.join(root, sub))
        seen = set()
        for c in cands:
            for p in (c, os.path.join(c, "SiderAddons"), os.path.join(c, "sider")):
                if p in seen: continue
                seen.add(p)
                if self.valid(p): return p
        return ""

    @property
    def root(self): return self.cfg.get("folder", "")
    def mods(self): return os.path.join(self.root, "modules")
    def pf(self): return os.path.join(self.mods(), "ec27_Profiles.ini")
    def sf(self): return os.path.join(self.mods(), "ec27_Settings.ini")

    # ---- backup
    def backup(self):
        if self.backed_up or not self.valid(self.root): return
        d = os.path.join(self.root, "EC27_Backup", "studio_" + datetime.datetime.now().strftime("%Y%m%d_%H%M%S"), "modules")
        os.makedirs(d, exist_ok=True)
        for p in (self.pf(), self.sf()):
            if os.path.isfile(p): shutil.copy2(p, d)
        self.backed_up = True

    # ---- profiles
    def read_profiles(self):
        """-> ordered list of {name, gp, adv, ref|None}"""
        path = self.pf()
        if not os.path.isfile(path): return [], False, True
        txt, bom, crlf = read_text(path)
        sections, order, cur = {}, [], None
        for line in txt.split("\n"):
            m = re.match(r"^\s*\[([^\]]+)\]", line)
            if m:
                cur = m.group(1); sections[cur] = {}; order.append(cur); continue
            if cur is None: continue
            m = re.match(r"^\s*([\w]+)\s*=\s*(.*?)\s*$", line)
            if m and m.group(2) != "": sections[cur][m.group(1)] = m.group(2)
        out = []
        for name in order:
            if name.endswith("_ADV") or name.endswith("_REF"): continue
            out.append(dict(name=name, gp=sections.get(name, {}), adv=sections.get(name + "_ADV", {}),
                            ref=sections.get(name + "_REF")))
        return out, bom, crlf

    def write_profiles(self, profs, bom, crlf):
        self.backup()
        lines = []
        for p in profs:
            lines.append("[%s]" % p["name"])
            for k in GP_KEYS:
                if k in p["gp"]: lines.append("%s = %s" % (k, p["gp"][k]))
            for k, v in p["gp"].items():            # unknown keys survive
                if k not in GP_KEYS: lines.append("%s = %s" % (k, v))
            lines.append("")
            if p["adv"]:
                lines.append("[%s_ADV]" % p["name"])
                for k in ADV_KEYS:
                    if k in p["adv"]: lines.append("%s = %s" % (k, p["adv"][k]))
                for k, v in p["adv"].items():
                    if k not in ADV_KEYS: lines.append("%s = %s" % (k, v))
                lines.append("")
            if p.get("ref"):
                lines.append("[%s_REF]" % p["name"])
                for k in REF_KEYS:
                    if k in p["ref"]: lines.append("%s = %s" % (k, p["ref"][k]))
                lines.append("")
        write_text(self.pf(), "\n".join(lines), bom, crlf)

    @staticmethod
    def clean_vals(d, keys, ref=False):
        out = {}
        for k in keys:
            if k not in d: continue
            v = d[k]
            if k == "mode":
                v = str(v).upper()
                if v not in REF_MODES: raise ValueError("bad referee mode: %s" % v)
                out[k] = v; continue
            try: f = float(v)
            except Exception: raise ValueError("not a number: %s = %r" % (k, v))
            if f != f or abs(f) > 1e6: raise ValueError("out of range: %s" % k)
            if ref and k != "foul_thresh": out[k] = str(int(round(f)))
            else: out[k] = "%.3f" % f
        return out

    def op_profile(self, body):
        op = body.get("op")
        profs, bom, crlf = self.read_profiles()
        by = {p["name"]: p for p in profs}
        name = body.get("name", "")
        if op in ("save", "clone", "rename", "new") and not NAME_RE.match(body.get("new", name) or ""):
            raise ValueError("bad name")
        if op == "save":
            if name not in by: raise ValueError("unknown preset")
            p = by[name]
            if "gp" in body: p["gp"].update(self.clean_vals(body["gp"], GP_KEYS))
            if "adv" in body: p["adv"].update(self.clean_vals(body["adv"], ADV_KEYS))
            if "ref" in body:
                p["ref"] = None if body["ref"] is None else self.clean_vals(body["ref"], REF_KEYS, True)
        elif op in ("clone", "new"):
            new = body["new"]
            if new in by or (new + "_ADV") in by: raise ValueError("name exists")
            if new.endswith("_ADV") or new.endswith("_REF"): raise ValueError("name may not end with _ADV/_REF")
            src = by.get(name) if op == "clone" else (profs[0] if profs else None)
            q = json.loads(json.dumps(src)) if src else dict(gp={}, adv={}, ref=None)
            q["name"] = new
            profs.append(q)
        elif op == "rename":
            new = body["new"]
            if name not in by: raise ValueError("unknown preset")
            if new in by: raise ValueError("name exists")
            if new.endswith("_ADV") or new.endswith("_REF"): raise ValueError("name may not end with _ADV/_REF")
            by[name]["name"] = new
            if self.get_settings().get("active_profile") == name: self.set_settings({"active_profile": new})
        elif op == "delete":
            if len(profs) <= 1: raise ValueError("cannot delete the last preset")
            profs = [p for p in profs if p["name"] != name]
        elif op == "activate":
            if name not in by: raise ValueError("unknown preset")
            self.set_settings({"active_profile": name})
            return {"ok": True}
        else:
            raise ValueError("unknown op")
        self.write_profiles(profs, bom, crlf)
        return {"ok": True}

    # ---- settings
    def get_settings(self):
        p = self.sf()
        d = {}
        if os.path.isfile(p):
            txt, _, _ = read_text(p)
            for line in txt.split("\n"):
                m = re.match(r"^\s*(\w+)\s*=\s*(.*?)\s*$", line)
                if m and not line.lstrip().startswith(";"): d[m.group(1)] = m.group(2)
        return d

    ALLOWED = re.compile(r"^(active_profile|realism|lang|charset|ref_(mode|foul_thresh|yellow_prob|red_prob|foul_severity|h40|a40|h60|a60|drunk_interval))$")

    def set_settings(self, kv):
        p = self.sf()
        for k, v in kv.items():
            if not self.ALLOWED.match(k): raise ValueError("setting not allowed: " + k)
            if k == "lang" and v not in LANGS: raise ValueError("bad language")
            if k == "charset" and v not in ("ascii", "utf8"): raise ValueError("bad charset")
            if k == "realism" and str(v) not in ("0", "1"): raise ValueError("bad realism")
            if k == "ref_mode" and str(v).upper() not in REF_MODES: raise ValueError("bad mode")
            if "\n" in str(v) or "\r" in str(v): raise ValueError("bad value")
        self.backup()
        if os.path.isfile(p): txt, bom, crlf = read_text(p)
        else: txt, bom, crlf = "; EC27 Gameplay Suite - global settings\n", False, True
        lines = txt.split("\n")
        for k, v in kv.items():
            v = str(v)
            idx = next((i for i, l in enumerate(lines) if re.match(r"^\s*%s\s*=" % re.escape(k), l)), None)
            if idx is not None: lines[idx] = "%s=%s" % (k, v)
            else:
                at = next((i for i, l in enumerate(lines) if re.match(r"^\s*realism\s*=", l)), 0)
                lines.insert(at + 1, "%s=%s" % (k, v))
        write_text(p, "\n".join(lines), bom, crlf)
        return {"ok": True}

    # ---- status / hub
    def status(self):
        root = self.root
        ok = self.valid(root)
        st = dict(folder=root, found=ok, ui_lang=self.cfg.get("ui_lang", "tr"), version=VERSION)
        if not ok: return st
        st["files"] = {n: os.path.isfile(os.path.join(self.mods(), n)) for n in ("ec27.lua", "ec27_Profiles.ini", "ec27_Settings.ini")}
        st["ini_has_module"] = False
        try:
            txt, _, _ = read_text(os.path.join(root, "sider.ini"))
            st["ini_has_module"] = any(re.match(r'^\s*lua\.module\s*=\s*"ec27\.lua"', l, re.I) for l in txt.split("\n"))
            st["old_mods_active"] = [m for m in ("fl27_referee.lua", "realism-score.lua")
                                     if any(re.match(r'^\s*lua\.module\s*=\s*"%s"' % re.escape(m), l, re.I) for l in txt.split("\n"))]
        except Exception: pass
        st["last_log"] = ""
        lg = os.path.join(root, "sider.log")
        if os.path.isfile(lg):
            try:
                with open(lg, "rb") as f:
                    data = f.read().decode("utf-8", "replace")
                ms = [l for l in data.split("\n") if ("[EC27 Suite" in l or "[EC27 Super Version" in l)]
                st["last_log"] = ms[-1].strip() if ms else ""
                st["log_time"] = os.path.getmtime(lg)
            except Exception: pass
        st["settings"] = self.get_settings()
        return st

    def archive(self):
        """The EC27 Archive index (read only). Nothing here is ever written by the Studio."""
        if not self.valid(self.root): return {"careers": []}
        folder = os.path.join(self.root, "content", "world-archive")
        fp = os.path.join(folder, "careers", "index.json")
        try:
            with open(fp, "rb") as f:
                d = json.loads(f.read().decode("utf-8-sig"))
            if not isinstance(d, dict): d = {"careers": []}
        except Exception:
            d = {"careers": []}
        d["folder"] = folder
        d["folder_exists"] = os.path.isdir(folder)
        return d

    def open_archive_folder(self):
        """Opens the fixed archive folder in Explorer. Only this one path, nothing from the request."""
        if not self.valid(self.root): raise ValueError("no Sider folder")
        folder = os.path.join(self.root, "content", "world-archive")
        if not os.path.isdir(folder): raise ValueError("archive folder does not exist yet (it is created when you enter a Master League)")
        if hasattr(os, "startfile"): os.startfile(folder)
        return {"ok": True}

    def hub(self):
        """EmreCakir apps found next to the game (FLMarkt ...). Only these exact paths can be launched."""
        found = []
        if not self.valid(self.root): return found
        game = os.path.dirname(self.root.rstrip("\\/"))
        try:
            for d in sorted(os.listdir(game)):
                if not d.lower().startswith("flmarkt"): continue
                dp = os.path.join(game, d)
                if not os.path.isdir(dp): continue
                for dirpath, dirs, files in os.walk(dp):
                    if dirpath[len(dp):].count(os.sep) > 2:
                        dirs[:] = []; continue
                    dirs[:] = [x for x in dirs if x not in ("_internal", "node_modules", "__pycache__")]
                    for f in files:
                        if f.lower().endswith(".exe") and "unins" not in f.lower():
                            found.append(dict(folder=d, name=f, path=os.path.join(dirpath, f)))
        except Exception: pass
        return found[:40]

ST = Studio()
TOKEN = secrets.token_urlsafe(16)

# ------------------------------------------------------------------ http
MIME = {".html": "text/html; charset=utf-8", ".js": "text/javascript; charset=utf-8", ".css": "text/css; charset=utf-8",
        ".json": "application/json; charset=utf-8", ".png": "image/png", ".ico": "image/x-icon", ".svg": "image/svg+xml"}

class H(BaseHTTPRequestHandler):
    server_version = "ECStudio/" + VERSION
    def log_message(self, *a): pass

    def _send(self, code, body, ctype="application/json; charset=utf-8"):
        if isinstance(body, (dict, list)): body = json.dumps(body, ensure_ascii=False).encode("utf-8")
        elif isinstance(body, str): body = body.encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", ctype); self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers(); self.wfile.write(body)

    def _host_ok(self):
        h = (self.headers.get("Host") or "").split(":")[0]
        return h in ("127.0.0.1", "localhost")

    def do_GET(self):
        if not self._host_ok(): return self._send(403, {"error": "forbidden"})
        path = self.path.split("?")[0]
        if path.startswith("/api/"): return self._api("GET", path, None)
        if path in ("/", "/index.html"):
            html = open(os.path.join(web_dir(), "index.html"), encoding="utf-8").read().replace("__TOKEN__", TOKEN)
            return self._send(200, html, MIME[".html"])
        fp = os.path.normpath(os.path.join(web_dir(), path.lstrip("/")))
        if not fp.startswith(os.path.normpath(web_dir())) or not os.path.isfile(fp): return self._send(404, {"error": "not found"})
        return self._send(200, open(fp, "rb").read(), MIME.get(os.path.splitext(fp)[1].lower(), "application/octet-stream"))

    def do_POST(self):
        if not self._host_ok(): return self._send(403, {"error": "forbidden"})
        n = int(self.headers.get("Content-Length") or 0)
        try: body = json.loads(self.rfile.read(n).decode("utf-8") or "{}")
        except Exception: return self._send(400, {"error": "bad json"})
        return self._api("POST", self.path.split("?")[0], body)

    def _api(self, method, path, body):
        if self.headers.get("X-Studio-Token") != TOKEN: return self._send(403, {"error": "bad token"})
        ST.last_ping = time.time()
        try:
            with ST.lock:
                if path == "/api/ping": return self._send(200, {"ok": True})
                if path == "/api/state":
                    return self._send(200, ST.status())
                if path == "/api/profiles":
                    profs, _, _ = ST.read_profiles()
                    return self._send(200, {"profiles": profs, "active": ST.get_settings().get("active_profile", "")})
                if path == "/api/profile" and method == "POST": return self._send(200, ST.op_profile(body))
                if path == "/api/settings" and method == "POST": return self._send(200, ST.set_settings(body))
                if path == "/api/folder" and method == "POST":
                    p = str(body.get("path", "")).strip().strip('"')
                    if not ST.valid(p): return self._send(400, {"error": "no sider.ini + modules folder there"})
                    ST.cfg["folder"] = p; ST.backed_up = False; ST.save_cfg()
                    return self._send(200, ST.status())
                if path == "/api/ui_lang" and method == "POST":
                    if body.get("lang") in LANGS: ST.cfg["ui_lang"] = body["lang"]; ST.save_cfg()
                    return self._send(200, {"ok": True})
                if path == "/api/hub": return self._send(200, ST.hub())
                if path == "/api/archive": return self._send(200, ST.archive())
                if path == "/api/open_archive" and method == "POST": return self._send(200, ST.open_archive_folder())
                if path == "/api/launch" and method == "POST":
                    p = body.get("path", "")
                    if p not in [h["path"] for h in ST.hub()]: return self._send(403, {"error": "not allowed"})
                    if hasattr(os, "startfile"): os.startfile(p)
                    return self._send(200, {"ok": True})
                if path == "/api/quit" and method == "POST":
                    threading.Thread(target=lambda: (time.sleep(0.3), os._exit(0)), daemon=True).start()
                    return self._send(200, {"ok": True})
            return self._send(404, {"error": "unknown endpoint"})
        except ValueError as e:
            return self._send(400, {"error": str(e)})
        except Exception as e:
            return self._send(500, {"error": "%s: %s" % (type(e).__name__, e)})

def open_window(url):
    cands = []
    for env in ("PROGRAMFILES(X86)", "PROGRAMFILES", "LOCALAPPDATA"):
        b = os.environ.get(env)
        if not b: continue
        cands += [os.path.join(b, "Microsoft", "Edge", "Application", "msedge.exe"),
                  os.path.join(b, "Google", "Chrome", "Application", "chrome.exe")]
    for c in cands:
        if os.path.isfile(c):
            try:
                subprocess.Popen([c, "--app=" + url, "--window-size=1320,860", "--no-first-run"]); return
            except Exception: pass
    webbrowser.open(url)

def main():
    port = 0
    args = sys.argv[1:]
    nobrowser = "--no-browser" in args
    if "--port" in args: port = int(args[args.index("--port") + 1])
    if "--dir" in args:
        d = args[args.index("--dir") + 1]
        if ST.valid(d): ST.cfg["folder"] = d
    srv = ThreadingHTTPServer(("127.0.0.1", port), H)
    url = "http://127.0.0.1:%d/" % srv.server_address[1]
    print(APP, VERSION, url)
    if nobrowser: print("TOKEN=" + TOKEN)
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    if not nobrowser: open_window(url)
    ST.last_ping = time.time()
    started = time.time()
    try:
        while True:
            time.sleep(2)
            # close when the window is gone (no ping for 25 s), but never before the first page load
            if not nobrowser and time.time() - ST.last_ping > 25 and time.time() - started > 30: break
    except KeyboardInterrupt:
        pass

if __name__ == "__main__":
    main()
