"""Check the final release payload rather than relying on the checkout alone."""
from pathlib import Path
import os, plistlib, zipfile

with zipfile.ZipFile("Sakoo.ipa") as ipa:
    base = "Payload/Sakoo.app/"
    info = plistlib.loads(ipa.read(base+"Info.plist"))
    build = info["CFBundleVersion"]
    assert build == os.environ.get("GITHUB_RUN_NUMBER", build)
    assert info["CFBundleIdentifier"] == "app.sakoo.journal"
    label = f"{info['CFBundleShortVersionString']} ({build})"
    assert info["SakooBuild"] == "v"+label
    if os.getenv("GITHUB_ACTIONS"):
        client = info["GoogleClientID"]
        scheme = ".".join(reversed(client.split(".")))
        assert client.endswith(".apps.googleusercontent.com")
        assert scheme in info["CFBundleURLTypes"][0]["CFBundleURLSchemes"]
    for path in Path("ios/Web").rglob("*"):
        if not path.is_file():
            continue
        expected = path.read_bytes()
        if path.name == "index.html":
            meta = f'<meta name="sakoo-build" content="{label}">'
            expected = expected.replace(b"</head>",meta.encode()+b"</head>")
        assert ipa.read(base+str(path.relative_to("ios"))) == expected, path
    print("Verified Sakoo", label)
