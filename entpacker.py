#!/usr/bin/env python3
"""Worker part of the Entpacker.

    entpacker.py liste <archive>              -> one JSON line with the contents
    entpacker.py entpacken <archive> <target> -> progress, finally "fertig <folder>"
    entpacker.py suchen <folder>              -> archives in it, newest first (JSON)

zip and tar (.gz .bz2 .xz .zst) are handled by Python itself, everything else
(rar, 7z, iso, cab, ...) by bsdtar. Paths that lead out of the target (../,
absolute) are not extracted.

<target> is the desired folder. If the archive consists of exactly one folder
at the top, its contents land directly in <target> (no target/target/...). If
<target> already exists, " (2)", " (3)", ... is appended.
"""
import json
import os
import shutil
import subprocess
import sys
import tarfile
import zipfile

AUDIO = {".mp3", ".flac", ".ogg", ".oga", ".opus", ".m4a", ".aac", ".wav", ".wma", ".aiff", ".alac"}


def art(path):
    if zipfile.is_zipfile(path):
        return "zip"
    try:
        if tarfile.is_tarfile(path):
            return "tar"
    except Exception:
        pass
    return "bsdtar"


def eintraege(path):
    """-> [(name, size, is_folder)]"""
    a = art(path)
    if a == "zip":
        with zipfile.ZipFile(path) as z:
            return [(i.filename.rstrip("/"), i.file_size, i.is_dir()) for i in z.infolist()], \
                   any(i.flag_bits & 1 for i in z.infolist())
    if a == "tar":
        with tarfile.open(path) as t:
            return [(m.name.rstrip("/"), m.size, m.isdir()) for m in t.getmembers()], False
    r = subprocess.run(["bsdtar", "-tvf", path], capture_output=True, text=True)
    if r.returncode != 0:
        raise RuntimeError(r.stderr.strip() or "not a readable archive")
    out = []
    for line in r.stdout.splitlines():
        teile = line.split(None, 8)
        if len(teile) < 9:
            continue
        name = teile[8].split(" -> ")[0]
        out.append((name.rstrip("/"), int(teile[4]) if teile[4].isdigit() else 0, line.startswith("d")))
    return out, False


def sicher(name):
    n = os.path.normpath(name)
    return n and not n.startswith("..") and not os.path.isabs(n) and n != "."


def oben(liste):
    """Common top-level folder, if there is exactly one."""
    teile = {n.split("/", 1)[0] for n, _, _ in liste if n}
    if len(teile) != 1:
        return None
    kopf = teile.pop()
    if any(n == kopf and not d for n, _, d in liste):
        return None                  # single file, not a folder
    return kopf


def freier_ordner(ziel):
    if not os.path.exists(ziel):
        return ziel
    i = 2
    while os.path.exists(f"{ziel} ({i})"):
        i += 1
    return f"{ziel} ({i})"


def sag(*teile):
    print(*teile, flush=True)


def baum(items):
    """Add missing folders and sort as a tree: folders before files,
    contents directly below their folder."""
    ordner = {n for n, _, d in items if d}
    for n, _, _ in items:
        teile = n.split("/")
        for i in range(1, len(teile)):
            ordner.add("/".join(teile[:i]))
    alle = {n: (n, s, d) for n, s, d in items if n and not d}
    for o in ordner:
        alle[o] = (o, 0, True)

    def key(e):
        teile = e[0].split("/")
        return [(0, t.lower()) for t in teile[:-1]] + [(0 if e[2] else 1, teile[-1].lower())]
    return sorted(alle.values(), key=key)


def format_name(path, a):
    n = os.path.basename(path).lower()
    for e in ("tar.gz", "tar.bz2", "tar.xz", "tar.zst"):
        if n.endswith("." + e):
            return e
    ext = os.path.splitext(n)[1].lstrip(".")
    return ext or a


def liste(path):
    items, passwort = eintraege(path)
    items = baum(items)
    dateien = [(n, s) for n, s, d in items if not d and n]
    sag(json.dumps({
        "archiv": path,
        "art": format_name(path, art(path)),
        "groesse": os.path.getsize(path),
        "entpackt": sum(s for _, s in dateien),
        "dateien": len(dateien),
        "oben": oben(items),
        "passwort": passwort,
        "audio": sum(1 for n, _ in dateien if os.path.splitext(n)[1].lower() in AUDIO),
        "eintraege": [{"name": n, "groesse": s, "ordner": d} for n, s, d in items if n][:5000],
    }, ensure_ascii=False))


def entpacken(path, ziel):
    items, passwort = eintraege(path)
    if passwort:
        raise RuntimeError("archive is password protected")
    kopf = oben(items)
    ziel = freier_ordner(os.path.abspath(ziel))
    tmp = ziel + ".entpacken"
    shutil.rmtree(tmp, ignore_errors=True)
    os.makedirs(tmp)
    dateien = [n for n, _, d in items if not d and n]
    gesamt = max(1, len(dateien))
    a = art(path)
    try:
        if a == "zip":
            with zipfile.ZipFile(path) as z:
                for i, info in enumerate(z.infolist()):
                    if not sicher(info.filename):
                        continue
                    z.extract(info, tmp)
                    if not info.is_dir():
                        sag("fortschritt", i + 1, gesamt, info.filename)
        elif a == "tar":
            with tarfile.open(path) as t:
                n = 0
                for m in t:
                    if not sicher(m.name):
                        continue
                    t.extract(m, tmp, filter="data")
                    if m.isfile():
                        n += 1
                        sag("fortschritt", n, gesamt, m.name)
        else:
            p = subprocess.Popen(["bsdtar", "-xvf", path, "-C", tmp], stderr=subprocess.PIPE, text=True)
            n = 0
            for line in p.stderr:
                if line.startswith("x "):
                    n += 1
                    sag("fortschritt", min(n, gesamt), gesamt, line[2:].strip())
            if p.wait() != 0:
                raise RuntimeError("bsdtar could not extract everything")
        # a single folder at the top -> its contents become the target
        quelle = os.path.join(tmp, kopf) if kopf and os.path.isdir(os.path.join(tmp, kopf)) else tmp
        os.rename(quelle, ziel)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    sag("fertig", ziel)


ENDUNGEN = (".zip", ".rar", ".7z", ".tar", ".tgz", ".tbz2", ".txz", ".tzst", ".gz", ".bz2",
            ".xz", ".zst", ".iso", ".cab", ".jar", ".apk", ".cpio", ".lha", ".lzh")


def suchen(ordner):
    out = []
    try:
        for n in os.listdir(ordner):
            p = os.path.join(ordner, n)
            if n.lower().endswith(ENDUNGEN) and os.path.isfile(p):
                st = os.stat(p)
                out.append({"pfad": p, "name": n, "groesse": st.st_size, "zeit": st.st_mtime})
    except OSError:
        pass
    out.sort(key=lambda e: -e["zeit"])
    sag(json.dumps(out[:30], ensure_ascii=False))


def main():
    try:
        if sys.argv[1] == "suchen":
            suchen(sys.argv[2])
        elif sys.argv[1] == "liste":
            liste(sys.argv[2])
        elif sys.argv[1] == "entpacken":
            entpacken(sys.argv[2], sys.argv[3])
    except Exception as e:
        sag("fehler", str(e) or type(e).__name__)
        sys.exit(1)


if __name__ == "__main__":
    main()
