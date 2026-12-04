#!/usr/bin/env python3
"""Bundle the Lua sources into a separate local Tabletop Simulator save."""

import argparse
import json
from pathlib import Path
import subprocess
import tempfile
from urllib.parse import urlsplit


FIGHTING_GOLD_PATH = "/ugc/772851077419475617/3F48A2E239F60E5B2404935D2A885FC410E50055"


def remove_stale_music(save):
    music = save.get("MusicPlayer")
    if music and urlsplit(music.get("CurrentAudioURL", "")).path.rstrip("/") == FIGHTING_GOLD_PATH:
        music["CurrentAudioTitle"] = ""
        music["CurrentAudioURL"] = ""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("base_save", type=Path, help="Local copy of Meï's TTS save")
    parser.add_argument("output_save", type=Path, help="Path to a new TTS save")
    args = parser.parse_args()
    if args.output_save.exists():
        parser.error(f"output already exists: {args.output_save}")

    save = json.loads(args.base_save.read_text(encoding="utf-8-sig"))
    source = Path(__file__).resolve().parent
    with tempfile.TemporaryDirectory() as directory:
        work = Path(directory)
        (work / "Kdm").symlink_to(source, target_is_directory=True)
        bundle = work / "bundle.lua"
        subprocess.run(
            ["luabundler", "bundle", "Kdm/Global.ttslua", "-p", "?.ttslua", "-o", str(bundle)],
            cwd=work,
            check=True,
        )
        save["LuaScript"] = bundle.read_text(encoding="utf-8")

    remove_stale_music(save)
    save["SaveName"] = "People of the Fork (Local Build)"
    with args.output_save.open("x", encoding="utf-8") as output:
        json.dump(save, output, ensure_ascii=True)
        output.write("\n")


if __name__ == "__main__":
    main()
