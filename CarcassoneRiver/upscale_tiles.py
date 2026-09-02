# Upscale every image in tiles/ 4x via the local ComfyUI instance
# (RealESRGAN_x4plus) into tiles_upscaled/, same structure, PNG output.
# Run with:  uv run --with requests upscale_tiles.py
import time
from pathlib import Path

import requests

API = "http://172.17.0.1:8189"
SRC = Path(__file__).parent / "tiles"
DST = Path(__file__).parent / "tiles_upscaled"
UPLOAD_SUBFOLDER = "carc_tiles"
MODEL = "RealESRGAN_x4plus.safetensors"


def workflow(image_ref: str, prefix: str) -> dict:
    return {
        "1": {"class_type": "LoadImage", "inputs": {"image": image_ref}},
        "2": {"class_type": "UpscaleModelLoader", "inputs": {"model_name": MODEL}},
        "3": {"class_type": "ImageUpscaleWithModel",
              "inputs": {"upscale_model": ["2", 0], "image": ["1", 0]}},
        "4": {"class_type": "SaveImage",
              "inputs": {"images": ["3", 0], "filename_prefix": prefix}},
    }


def upscale_one(src: Path, dst: Path) -> None:
    with src.open("rb") as fh:
        r = requests.post(
            f"{API}/upload/image",
            files={"image": (src.name, fh, "image/jpeg")},
            data={"subfolder": UPLOAD_SUBFOLDER, "overwrite": "true"},
            timeout=30,
        )
    r.raise_for_status()
    up = r.json()
    image_ref = f"{up.get('subfolder', UPLOAD_SUBFOLDER)}/{up['name']}"

    prefix = f"carc_upscaled/{src.parent.name}/{src.stem}"
    r = requests.post(f"{API}/prompt", json={"prompt": workflow(image_ref, prefix)},
                      timeout=30)
    r.raise_for_status()
    pid = r.json()["prompt_id"]

    for _ in range(300):
        hist = requests.get(f"{API}/history/{pid}", timeout=30).json()
        if pid in hist:
            status = hist[pid].get("status", {})
            if status.get("status_str") == "error":
                raise RuntimeError(f"ComfyUI error for {src}: {status}")
            outputs = hist[pid].get("outputs", {})
            if outputs:
                img = outputs["4"]["images"][0]
                r = requests.get(f"{API}/view",
                                 params={"filename": img["filename"],
                                         "subfolder": img.get("subfolder", ""),
                                         "type": img["type"]},
                                 timeout=60)
                r.raise_for_status()
                dst.write_bytes(r.content)
                return
        time.sleep(0.2)
    raise TimeoutError(f"timed out waiting for {src}")


def main() -> None:
    requests.get(f"{API}/system_stats", timeout=5).raise_for_status()
    images = sorted(SRC.glob("*/*.jpeg"))
    print(f"{len(images)} images to upscale")
    done = 0
    for src in images:
        dst = DST / src.parent.name / f"{src.stem}.png"
        dst.parent.mkdir(parents=True, exist_ok=True)
        if dst.exists():
            done += 1
            continue
        upscale_one(src, dst)
        done += 1
        if done % 20 == 0:
            print(f"  {done}/{len(images)}")
    print(f"done: {done}/{len(images)}")


if __name__ == "__main__":
    main()
