"""Configure the downloaded MicroAct IPA in place before signing it."""

import argparse
from copy import copy
import json
import os
from pathlib import Path
import re
import shutil
from tempfile import NamedTemporaryFile
from zipfile import BadZipFile, ZipFile


CODE_ASSET = (
    "Payload/Runner.app/Frameworks/App.framework/flutter_assets/assets/ios_laptop_code.txt"
)
CODE_PATTERN = re.compile(r"[a-fA-F0-9]{16,64}")


def provision_ipa(ipa: Path, code: str) -> bool:
    if not isinstance(code, str) or not CODE_PATTERN.fullmatch(code):
        raise ValueError("The local MicroAct laptop code has an unexpected format.")

    temp_path = None
    try:
        with ZipFile(ipa) as original:
            if original.namelist().count(CODE_ASSET) != 1:
                raise ValueError(
                    "This IPA predates automatic server switching. Download the new build first."
                )
            existing = original.read(CODE_ASSET).decode("ascii").strip()
            if existing == code:
                return False
            if existing != "unconfigured" and not CODE_PATTERN.fullmatch(existing):
                raise ValueError("The IPA's laptop configuration is invalid.")

            with NamedTemporaryFile(dir=ipa.parent, suffix=".tmp", delete=False) as output:
                temp_path = Path(output.name)
                with ZipFile(output, "w") as provisioned:
                    provisioned.comment = original.comment
                    for member in original.infolist():
                        with provisioned.open(copy(member), "w") as target:
                            if member.filename == CODE_ASSET:
                                target.write(code.encode("ascii") + b"\n")
                            else:
                                with original.open(member) as data:
                                    shutil.copyfileobj(data, target)

        os.replace(temp_path, ipa)
        return True
    finally:
        if temp_path is not None:
            temp_path.unlink(missing_ok=True)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ipa", type=Path, help="Unsigned IPA from GitHub Actions")
    args = parser.parse_args()
    config_path = Path(os.environ["LOCALAPPDATA"]) / "MicroAct" / "demo-build.json"
    try:
        code = json.loads(config_path.read_text(encoding="utf-8"))["MICROACT_DEMO_CODE"]
        changed = provision_ipa(args.ipa, code)
    except (OSError, ValueError, KeyError, TypeError, BadZipFile) as error:
        parser.exit(1, f"MicroAct: {error}\n")
    status = "Updated" if changed else "Already configured"
    print(f"{status}: {args.ipa.resolve()}")


if __name__ == "__main__":
    main()
