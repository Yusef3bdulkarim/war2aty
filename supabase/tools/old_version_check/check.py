import base64
import json
import sys
import time
import urllib.error
import urllib.request
import uuid
from pathlib import Path

APP_VERSION = "1.0.2"
PAPER = Path(__file__).with_name("paper.png")
NO_CANDIDATES = {"dates": [], "times": [], "amounts": [], "phones": [], "references": []}


def send(project, method, path, body=None, token=None):
    headers = {
        "apikey": project["SUPABASE_ANON_KEY"],
        "Content-Type": "application/json",
        "x-request-id": str(uuid.uuid4()),
    }
    if token:
        headers["Authorization"] = f"Bearer {token}"
    data = None if body is None else json.dumps(body).encode()
    request = urllib.request.Request(project["SUPABASE_URL"] + path, data, headers, method=method)
    started = time.time()
    try:
        with urllib.request.urlopen(request, timeout=45) as response:
            answer = json.loads(response.read())
    except urllib.error.HTTPError as error:
        sys.exit(f"{path}: {error.code} {error.read().decode()[:300]}")
    print(f"{path}: ok, {time.time() - started:.1f} s")
    return answer


def envelope():
    return {
        "schema_version": "2.0",
        "session_id": str(uuid.uuid4()),
        "installation_id": str(uuid.uuid4()),
        "app_version": APP_VERSION,
    }


def main(config_path):
    project = json.loads(Path(config_path).read_text(encoding="utf-8"))
    print(project["SUPABASE_URL"])
    token = send(project, "POST", "/auth/v1/signup", {})["access_token"]
    image = {"data": base64.b64encode(PAPER.read_bytes()).decode(), "mime_type": "image/png"}
    reading = send(
        project,
        "POST",
        "/functions/v1/ocr-document",
        {**envelope(), "input_type": "image", "image": image},
        token,
    )
    explanation = send(
        project,
        "POST",
        "/functions/v1/analyze-document",
        {
            **envelope(),
            "input_type": "text",
            "ocr_text": reading["ocr_text"],
            "detected_languages": ["ar"],
            "candidates": NO_CANDIDATES,
        },
        token,
    )
    print(explanation["status"], "|", explanation["summary"]["short"])
    print(send(project, "GET", "/functions/v1/get-usage", token=token))


main(sys.argv[1])
