import json
import logging
import os
import time
import urllib.error
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET
from collections import defaultdict

from prometheus_client import Gauge, start_http_server

logging.basicConfig(
    level=os.environ.get("LOG_LEVEL", "").upper() or logging.INFO,
    format="%(asctime)s %(levelname)s %(message)s",
    datefmt="%Y-%m-%dT%H:%M:%S",
)
logger = logging.getLogger(__name__)

movies_4k_only = Gauge("plex_movies_4k_only", "Movies that only have a 4K version")
shows_4k_only = Gauge("plex_shows_4k_only", "Shows with 4K episodes and no fallback")
last_scrape = Gauge(
    "plex_fallback_check_last_scrape", "Timestamp of last library check"
)

PLEX_URL = os.environ.get("PLEX_URL", "http://plex.plex.svc.cluster.local:32400")
PLEX_TOKEN = os.environ.get("PLEX_TOKEN", "")
PORT = int(os.environ.get("PORT", "9102"))
INTERVAL = int(os.environ.get("INTERVAL", "21600"))
NTFY_URL = os.environ.get(
    "NTFY_URL", f"https://ntfy.sh/{os.environ.get('NTFY_TOPIC', '')}"
)
UHD = "4k"
LIMIT = 3500
STATE_FILE = os.environ.get("STATE_FILE", "/data/state.json")

type Seasons = dict[str, list[int]]
type Tv = dict[str, Seasons]
type EpisodeKey = tuple[str, int, int]


def plex(path: str, **params: str) -> ET.Element:
    params["X-Plex-Token"] = PLEX_TOKEN
    url = f"{PLEX_URL}{path}?{urllib.parse.urlencode(params)}"
    with urllib.request.urlopen(url, timeout=120) as resp:
        return ET.fromstring(resp.read())


def resolutions(item: ET.Element) -> set[str]:
    return {m.get("videoResolution") or "sd" for m in item.findall("Media")}


def scan() -> tuple[list[str], Tv]:
    movie_media: defaultdict[str, set[str]] = defaultdict(set)
    episode_media: defaultdict[EpisodeKey, set[str]] = defaultdict(set)

    for section in plex("/library/sections").findall("Directory"):
        kind = section.get("type")
        key = section.get("key")
        if kind == "movie":
            for v in plex(f"/library/sections/{key}/all").iter("Video"):
                year = v.get("year")
                title = f"{v.get('title')} ({year})" if year else v.get("title") or ""
                movie_media[title] |= resolutions(v)
        elif kind == "show":
            for v in plex(f"/library/sections/{key}/all", type="4").iter("Video"):
                show = v.get("grandparentTitle") or v.get("title") or ""
                episode = (
                    show,
                    int(v.get("parentIndex") or 0),
                    int(v.get("index") or 0),
                )
                episode_media[episode] |= resolutions(v)

    tv: Tv = {}
    for (show, season, episode), res in sorted(episode_media.items()):
        if res == {UHD}:
            tv.setdefault(show, {}).setdefault(str(season), []).append(episode)

    return sorted(t for t, res in movie_media.items() if res == {UHD}), tv


def split(lines: list[str]) -> list[str]:
    out: list[str] = []
    cur: list[str] = []
    size = 0
    for line in lines:
        if cur and size + len(line) + 1 > LIMIT:
            out.append("\n".join(cur))
            cur = []
            size = 0
        cur.append(line)
        size += len(line) + 1
    if cur:
        out.append("\n".join(cur))
    return out


def notify(title: str, body: str) -> None:
    chunks = split(body.splitlines())
    for i, chunk in enumerate(chunks, 1):
        head = f"{title} ({i}/{len(chunks)})" if len(chunks) > 1 else title
        try:
            req = urllib.request.Request(
                NTFY_URL,
                data=chunk.encode(),
                headers={"Title": head, "Tags": "film_projector"},
                method="POST",
            )
            urllib.request.urlopen(req, timeout=10)
            logger.info(f"Sent notification {i}/{len(chunks)} to {NTFY_URL}")
        except Exception:
            logger.exception("ntfy failed")


def labels(movies: list[str], tv: Tv) -> set[str]:
    out = {f"Movie: {m}" for m in movies}
    for name, seasons in tv.items():
        for season, episodes in seasons.items():
            for episode in episodes:
                out.add(f"TV: {name} S{int(season):02d}E{episode:02d}")
    return out


def load_state() -> tuple[list[str], Tv]:
    try:
        with open(STATE_FILE) as f:
            data = json.load(f)
        movies = list(data.get("movies", []))
        tv = {
            entry["name"]: {
                str(s): list(eps) for s, eps in entry.get("seasons", {}).items()
            }
            for entry in data.get("tv", [])
        }
        return movies, tv
    except FileNotFoundError:
        return [], {}
    except Exception:
        logger.exception("state read failed")
        return [], {}


def save_state(movies: list[str], tv: Tv) -> None:
    tmp = f"{STATE_FILE}.tmp"
    try:
        os.makedirs(os.path.dirname(STATE_FILE), exist_ok=True)
        with open(tmp, "w") as f:
            json.dump(
                {
                    "updated": int(time.time()),
                    "movies": movies,
                    "tv": [
                        {"name": name, "seasons": seasons}
                        for name, seasons in tv.items()
                    ],
                },
                f,
                indent=2,
            )
        os.replace(tmp, STATE_FILE)
    except Exception:
        logger.exception("state write failed")


def delta(added: list[str], resolved: list[str]) -> str:
    parts = []
    if added:
        parts.append("New:\n" + "\n".join(added))
    if resolved:
        parts.append("Resolved:\n" + "\n".join(resolved))
    return "\n\n".join(parts)


def main() -> None:
    if not PLEX_TOKEN:
        raise SystemExit("PLEX_TOKEN is not set")
    logger.info("Starting Plex fallback checker")
    _ = start_http_server(PORT)

    prev_movies, prev_tv = load_state()
    previous = labels(prev_movies, prev_tv)

    while True:
        try:
            movies, tv = scan()
            last_scrape.set(time.time())
            movies_4k_only.set(len(movies))
            shows_4k_only.set(len(tv))
            current = labels(movies, tv)
            added = sorted(current - previous)
            resolved = sorted(previous - current)
            logger.info(f"{len(movies)} movies, {len(tv)} shows with no fallback")
            for line in sorted(current):
                logger.info(line)
            if added or resolved:
                if previous:
                    head = f"{len(added)} new, {len(resolved)} resolved"
                else:
                    head = f"{len(current)} 4K titles with no fallback"
                notify(head, delta(added, resolved))
                save_state(movies, tv)
                previous = current
        except urllib.error.HTTPError as e:
            logger.error(f"Plex HTTP error: {e.code}: {e.reason}")
        except urllib.error.URLError as e:
            logger.error(f"Plex URL error: {e.reason}")
        except Exception:
            logger.exception("Error checking library")
        time.sleep(INTERVAL)


if __name__ == "__main__":
    main()
