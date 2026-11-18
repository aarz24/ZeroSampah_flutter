"""Check the compiled APK for constructors used by ML Kit's reflection loader.

This checks DEX definitions rather than keep-rule text: R8 can retain a registrar
class while removing its constructor, leaving the QR camera unusable at runtime.
"""

import argparse
import json
import struct
from pathlib import Path
from zipfile import ZipFile


REGISTRARS = (
    "com.google.mlkit.common.internal.CommonComponentRegistrar",
    "com.google.mlkit.vision.common.internal.VisionCommonRegistrar",
    "com.google.mlkit.vision.barcode.internal.BarcodeRegistrar",
)


def _uleb(data, offset):
    value = 0
    for shift in range(0, 35, 7):
        byte = data[offset]
        offset += 1
        value |= (byte & 0x7F) << shift
        if not byte & 0x80:
            return value, offset
    raise ValueError("Invalid DEX integer.")


def _constructors(data):
    if not data.startswith(b"dex\n") or data[7] != 0:
        raise ValueError("Unsupported DEX header.")

    def uint(offset):
        return struct.unpack_from("<I", data, offset)[0]

    if uint(40) != 0x12345678:
        raise ValueError("Unsupported DEX byte order.")

    strings_offset = uint(60)
    types_offset = uint(68)
    protos_offset = uint(76)
    methods_offset = uint(92)

    def string(index):
        _, start = _uleb(data, uint(strings_offset + index * 4))
        # Only ASCII descriptors and method names are inspected here.
        return data[start:data.index(b"\0", start)].decode("utf-8", errors="replace")

    def type_name(index):
        return string(uint(types_offset + index * 4))

    expected = {"L" + name.replace(".", "/") + ";": name for name in REGISTRARS}
    retained = set()
    for index in range(uint(96)):
        definition = uint(100) + index * 32
        class_index = uint(definition)
        name = expected.get(type_name(class_index))
        if name is None:
            continue
        offset = uint(definition + 24)
        if offset == 0:
            continue
        counts = []
        for _ in range(4):
            count, offset = _uleb(data, offset)
            counts.append(count)
        for _ in range(counts[0] + counts[1]):
            _, offset = _uleb(data, offset)  # field index delta
            _, offset = _uleb(data, offset)  # access flags
        method_index = 0
        for _ in range(counts[2]):
            delta, offset = _uleb(data, offset)
            access, offset = _uleb(data, offset)
            code_offset, offset = _uleb(data, offset)
            method_index += delta
            owner, proto_index, name_index = struct.unpack_from(
                "<HHI", data, methods_offset + method_index * 8
            )
            proto = protos_offset + proto_index * 12
            parameters = uint(proto + 8)
            no_arguments = parameters == 0 or uint(parameters) == 0
            if (owner == class_index and string(name_index) == "<init>"
                    and no_arguments and access & 0x1 and code_offset
                    and type_name(uint(proto + 4)) == "V"):
                retained.add(name)
    return retained


def verify_scanner_registrars(apk):
    retained = set()
    with ZipFile(apk) as archive:
        for name in archive.namelist():
            if name.startswith("classes") and name.endswith(".dex") and "/" not in name:
                retained.update(_constructors(archive.read(name)))
    missing = sorted(set(REGISTRARS) - retained)
    if missing:
        raise ValueError("ML Kit public no-argument constructors missing: " + ", ".join(missing))
    return {"scannerRegistrarsRetained": True, "registrarCount": len(retained)}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apks", nargs="+", type=Path)
    args = parser.parse_args()
    for apk in args.apks:
        try:
            print(json.dumps({"file": apk.name, **verify_scanner_registrars(apk)}))
        except (ValueError, IndexError, struct.error) as error:
            print(json.dumps({"file": apk.name, "scannerRegistrarsRetained": False, "error": str(error)}))
            raise SystemExit(1)
