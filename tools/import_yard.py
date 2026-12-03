"""Install the freight yard's optional publisher artwork from supplied archives."""
import argparse
import shutil
import subprocess
import zipfile
from pathlib import Path

FILES = {
    "[FREE] Industrial Tileset.zip": {
        "FREE/Industrial Tileset - Free Pack 32p/2_Industrial_Tileset_1_Background.png": "industry",
    },
    "[FREE] Mine Tileset.zip": {
        "FREE/5. Mine Tileset - Starter Pack 32p/4_Foreground_1_Tile.png": "mine",
    },
    "1-Bit-Sci-Fi(Omniclause).zip": {
        "1-Bit-Sci-Fi(Omniclause)/Monitor/Monitor-Sheet.png": "monitor",
    },
    "Platformer.zip": {"Platformer/PurpleMountains.png": "horizon"},
    "Power-Station-Free-Tileset-Pixel-Art.zip": {
        "2 Background/Night/3.png": "station",
        "2 Background/Night/2.png": "skyline",
        "3 Objects/2 Decoration/13.png": "cabinet",
    },
    "truck asset.rar": {"truck asset/dump truck/dump truck.png": "truck"},
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archives", type=Path)
    source = parser.parse_args().archives
    target = Path(__file__).resolve().parents[1] / "assets/yard_local"
    target.mkdir(exist_ok=True)
    for archive, entries in FILES.items():
        for member, name in entries.items():
            if archive.endswith(".rar"):
                tar = shutil.which("bsdtar") or "/usr/bin/tar"
                data = subprocess.check_output([tar, "-xOf", source / archive, member])
            else:
                with zipfile.ZipFile(source / archive) as pack:
                    data = pack.read(member)
            if not data.startswith(b"\x89PNG\r\n\x1a\n"):
                raise ValueError(f"Expected a PNG in {archive}: {member}")
            (target / f"{name}.png").write_bytes(data)
            print(f"{archive} -> {name}.png")


if __name__ == "__main__":
    main()
