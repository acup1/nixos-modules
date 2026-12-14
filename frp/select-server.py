"""Measure authenticated connection setup, without publishing any probe proxies."""
from concurrent.futures import ThreadPoolExecutor
import json
import os
from pathlib import Path
import selectors
import statistics
import subprocess
import sys
import time

SUCCESS = b"login to server success"


def command(binary, path):
    return [binary, "--strict_config", "-c", str(path)]


def probe(binary, path, timeout=3.0):
    start = time.monotonic()
    proc = subprocess.Popen(command(binary, path), stdin=subprocess.DEVNULL,
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    buf = b""
    try:
        with selectors.DefaultSelector() as selector:
            selector.register(proc.stdout, selectors.EVENT_READ)
            while (remaining := timeout - (time.monotonic() - start)) > 0:
                if not selector.select(remaining):
                    break
                data = os.read(proc.stdout.fileno(), 8192)
                if not data:
                    break
                buf = buf[-len(SUCCESS):] + data
                if SUCCESS in buf:
                    return (time.monotonic() - start) * 1000
    finally:
        if proc.poll() is None:
            proc.terminate()
        try:
            proc.wait(timeout=0.5)
        except subprocess.TimeoutExpired:
            proc.kill()
            proc.wait()
        proc.stdout.close()
    return None


def endpoint(settings, key):
    protocol, port = key.split(":")
    transport = dict(settings.get("transport", {}), protocol=protocol)
    return dict(settings, serverPort=int(port), transport=transport, loginFailExit=True)


def choose(binary, settings, extra, directory):
    primary = settings.get("transport", {}).get("protocol", "tcp") + ":" + str(settings.get("serverPort", 7000))
    endpoints = list(dict.fromkeys([primary, *extra]))
    # Only the existing host, authentication method and transport are needed.
    # No proxy definitions, visitors, includes, admin listener or static client ID.
    base = {k: settings[k] for k in ("serverAddr", "auth", "user", "transport", "udpPacketSize") if k in settings}
    base["log"] = {"level": "info", "to": "console", "disablePrintColor": True}
    paths, samples = {}, {key: [] for key in endpoints}
    for key in endpoints:
        cfg = endpoint(base, key)
        cfg["transport"]["poolCount"] = 0
        path = directory / ("probe-" + key.replace(":", "-") + ".json")
        path.write_text(json.dumps(cfg))
        paths[key] = path

    with ThreadPoolExecutor(max_workers=min(len(paths), 6)) as pool:
        for _ in range(3):
            results = pool.map(lambda path: probe(binary, path), paths.values())
            for key, elapsed in zip(paths, results):
                if elapsed is not None:
                    samples[key].append(elapsed)
    for key, values in samples.items():
        median = f"{statistics.median(values):.1f} ms" if values else "unavailable"
        print(f"frpc setup {key}: {median} ({len(values)}/3)")
    candidates = [k for k in endpoints if len(samples[k]) >= 2]
    if not candidates:
        candidates = [k for k in endpoints if samples[k]]
    return min(candidates, key=lambda k: statistics.median(samples[k]), default=primary)


def run(binary, spec):
    os.umask(0o077)
    directory = Path(os.environ["RUNTIME_DIRECTORY"])
    settings = spec["settings"]
    winner = choose(binary, settings, spec["extra"], directory)
    print("Selected frpc endpoint", winner)
    config = directory / "active.json"
    config.write_text(json.dumps(endpoint(settings, winner)))
    os.execv(binary, command(binary, config))


if __name__ == "__main__":
    run(sys.argv[1], json.loads(Path(sys.argv[2]).read_text()))
