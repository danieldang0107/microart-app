"""Create a private IPA with this Windows laptop's MicroAct access code."""

import argparse
from copy import copy
import json
import os
from pathlib import Path
import re
import shutil
from zipfile import BadZipFile, ZipFile


CODE_ASSET = (
    "Payload/Runner.app/Frameworks/App.framework/flutter_assets/assets/ios_laptop_code.txt"
)


def provision_ipa(source: Path, destination: Path, code: str) -> None:
    if not re.fullmatch(r"[a-fA-F0-9]{16,64}", code):
        raise ValueError("The local MicroAct laptop code has an unexpected format.")
    with ZipFile(source) as original:
        if original.namelist().count(CODE_ASSET) != 1:
            raise ValueError("This IPA does not contain the laptop configuration asset. Download the new build.")
        if original.read(CODE_ASSET).strip() != b"unconfigured":
            raise ValueError("Use the original IPA downloaded from GitHub Actions.")

        with destination.open("xb") as output:
            try:
                with ZipFile(output, "w") as provisioned:
                    provisioned.comment = original.comment
                    for member in original.infolist():
                        with provisioned.open(copy(member), "w") as target:
                            if member.filename == CODE_ASSET:
                                target.write(code.encode("ascii") + b"\n")
                            else:
                                with original.open(member) as data:
                                    shutil.copyfileobj(data, target)
            except BaseException:
                output.close()
                destination.unlink(missing_ok=True)
                raise


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ipa", type=Path, help="Unsigned IPA from GitHub Actions")
    parser.add_argument("--output", type=Path, help="Destination for the private IPA")
    args = parser.parse_args()
    config_path = Path(os.environ["LOCALAPPDATA"]) / "MicroAct" / "demo-build.json"
    destination = args.output or args.ipa.with_name("MicroAct-iOS-Laptop.ipa")
    try:
        code = json.loads(config_path.read_text(encoding="utf-8"))["MICROACT_DEMO_CODE"]
        provision_ipa(args.ipa, destination, code)
    except (OSError, ValueError, KeyError, TypeError, BadZipFile) as error:
        parser.exit(1, f"MicroAct: {error}\n")
    print(f"Private IPA ready for Sideloadly: {destination.resolve()}")


if __name__ == "__main__":
    main()
