import json
import shutil
import struct
from pathlib import Path

import numpy as np

MODEL = Path("/model/phonemizer")
DIZIONE = Path("/model/code/dizione")
REPO_DIR = Path(__file__).resolve().parents[3]
ASSETS = REPO_DIR / "supabase" / "functions" / "_shared" / "speech" / "assets" / "dizione"
OUTPUT = ASSETS / "g2p.bin"
MAGIC = b"DZG2"
SETTINGS = ("letters", "symbols", "width", "hidden", "convs", "kernel", "layers", "slots")


def main():
    settings = json.loads((MODEL / "g2p.json").read_text(encoding="utf-8"))
    if settings["convs"] != 0:
        raise SystemExit("this build has convolution blocks; g2p.ts does not run them")
    arrays, data, offset = [], [], 0
    with np.load(MODEL / "g2p.npz") as weights:
        for name in weights.files:
            array = weights[name]
            if array.dtype != np.float32:
                raise SystemExit(f"{name} is {array.dtype}, not float32")
            arrays.append({"name": name, "shape": list(array.shape), "offset": offset})
            data.append(np.ascontiguousarray(array).astype("<f4").tobytes())
            offset += array.size
    header = json.dumps({"settings": {key: settings[key] for key in SETTINGS}, "arrays": arrays},
                        ensure_ascii=False, separators=(",", ":"), sort_keys=True).encode("utf-8")
    header += b" " * (-(len(MAGIC) + 4 + len(header)) % 4)
    ASSETS.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_bytes(MAGIC + struct.pack("<I", len(header)) + header + b"".join(data))
    shutil.copyfile(DIZIONE / "LICENSE", ASSETS / "LICENSE")
    print(f"{len(arrays)} arrays, {offset} floats -> {OUTPUT} ({OUTPUT.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
