"""
Extracts 24 curated 1920x1080 16:9 plates (LANCZOS downscaled from the 4K Bandicam
recording of Dead Channel v2.1.1) into assets/frames/ plus a 4x6 QA contact sheet.
"""

from __future__ import annotations

import io
import pathlib
import subprocess
from concurrent.futures import ThreadPoolExecutor

from PIL import Image, ImageDraw, ImageEnhance

SRC_VIDEO = pathlib.Path.home() / "Documents" / "Bandicam" / "Cyberpunk2077 2026-11-27 09-06-23-730.mp4"
FANFIC_DIR = pathlib.Path(__file__).resolve().parent
FRAMES_DIR = FANFIC_DIR / "assets" / "frames"
QA_GRID_PATH = FANFIC_DIR / "assets" / "frames_qa_grid.jpg"

# (filename, timestamp_sec, label)
FRAMES_SPEC = [
    ("plate_01_kabuki_sarcophagus.jpg",   76.0, "01 Kabuki 1986-X"),
    ("plate_02_greydock_rain.jpg",       188.0, "02 Grey Dock Wake"),
    ("plate_03_payphone_rime.jpg",       244.0, "03 Rime Payphone"),
    ("plate_04_coffin44_corridor.jpg",   356.0, "04 Coffin 44"),
    ("plate_05_grid_zero.jpg",           412.0, "05 Grid Sector Zero"),
    ("plate_06_grid_calibration.jpg",    468.0, "06 ICE Calibration"),
    ("plate_07_broken_beacon_ext.jpg",   580.0, "07 Broken Beacon Ext"),
    ("plate_08_vasko_bar.jpg",           636.0, "08 Vasko Bar"),
    ("plate_09_sable_booth.jpg",         748.0, "09 Sable Booth"),
    ("plate_10_freight_alley.jpg",       860.0, "10 Freight Alley"),
    ("plate_11_dr_koga_clinic.jpg",      916.0, "11 Dr. Koga Clinic"),
    ("plate_12_mercer_chamber.jpg",     1084.0, "12 Mercer Chamber"),
    ("plate_13_sensora_control.jpg",    1252.0, "13 Sensora Control"),
    ("plate_14_sensora_simstim.jpg",    1308.0, "14 SimStim 440x440"),
    ("plate_15_cryo_vault_entry.jpg",   1419.0, "15 Cryo Vault Entry"),
    ("plate_16_hex_rom_console.jpg",    1474.0, "16 Hex 1984 ROM"),
    ("plate_17_vault_purge_battle.jpg", 1584.0, "17 Vault Purge"),
    ("plate_18_solstice_mercer.jpg",    1749.0, "18 Solstice Mercer"),
    ("plate_19_ivory_villa_elena.jpg",  1914.0, "19 Ivory Villa Elena"),
    ("plate_20_ivory_villa_seal.jpg",   2079.0, "20 Pre-Split Wedge"),
    ("plate_21_deep_grid_ice.jpg",      2189.0, "21 Deep Grid ICE"),
    ("plate_22_deep_grid_portal.jpg",   2299.0, "22 Rime & Portal"),
    ("plate_23_ash_shore_clara.jpg",    2409.0, "23 Clara Ash Shore"),
    ("plate_24_mnemos_switch.jpg",      2574.0, "24 Mnemos Switch"),
]


def extract_one(args: tuple[int, tuple[str, float, str]]) -> tuple[int, str, Image.Image]:
    idx, (fname, ts, label) = args
    pre = max(0.0, ts - 1.5)
    post = ts - pre
    raw = subprocess.check_output([
        "ffmpeg", "-loglevel", "error",
        "-ss", f"{pre:.3f}", "-i", str(SRC_VIDEO),
        "-ss", f"{post:.3f}", "-frames:v", "1",
        "-vf", "scale=1920:1080:flags=lanczos",
        "-f", "image2pipe", "-vcodec", "png", "-"
    ])
    im = Image.open(io.BytesIO(raw)).convert("RGB")
    im = ImageEnhance.Contrast(im).enhance(1.03)
    im = ImageEnhance.Color(im).enhance(1.04)
    im = ImageEnhance.Sharpness(im).enhance(1.06)
    out = FRAMES_DIR / fname
    im.save(out, format="JPEG", quality=92, optimize=True)
    print(f"  [{idx+1:02d}/24] {fname} ({out.stat().st_size / 1024:.0f} KB) <- {ts:.1f}s")
    return idx, label, im


def main() -> None:
    assert SRC_VIDEO.is_file(), f"Missing video: {SRC_VIDEO}"
    FRAMES_DIR.mkdir(parents=True, exist_ok=True)
    with ThreadPoolExecutor(max_workers=4) as ex:
        results = list(ex.map(extract_one, enumerate(FRAMES_SPEC)))
    results.sort(key=lambda x: x[0])

    tw, th = 480, 270
    grid = Image.new("RGB", (4 * tw, 6 * th), (9, 8, 9))
    draw = ImageDraw.Draw(grid)
    for idx, label, im in results:
        r, c = divmod(idx, 4)
        x, y = c * tw, r * th
        grid.paste(im.resize((tw, th), Image.Resampling.LANCZOS), (x, y))
        draw.rectangle([x + 6, y + 6, x + 210, y + 28], fill=(9, 8, 9))
        draw.text((x + 12, y + 11), label, fill=(255, 158, 27))
    grid.save(QA_GRID_PATH, format="JPEG", quality=88)
    print(f"[QA GRID OK] {QA_GRID_PATH} ({grid.size})")


if __name__ == "__main__":
    main()
