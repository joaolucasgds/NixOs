"""Verify and provision the CachyOS EAC Secure Boot CA at bootloader install."""
import argparse
from collections import Counter
import fcntl
import hashlib
import os
from pathlib import Path
import stat
import struct
import subprocess
import sys
import tempfile
import uuid

EXPECTED = bytes.fromhex(
    "2DEC B643 0E3A D122 1A4E 6FD3 2000 297F "
    "13BE 51DC 76AB 76F4 1F26 FE44 C5E8 36AD"
)
GLOBAL = "8be4df61-93ca-11d2-aa0d-00e098032b8c"
IMAGE_DB = "d719b2cb-3d3a-4596-a3bc-dad00e67656f"
X509 = uuid.UUID("a5c059a1-94e4-4aa7-87b5-ab155c2bf072").bytes_le
ESL_HEADER = struct.Struct("<16sIII")
EFI = Path("/sys/firmware/efi/efivars")
STATE = Path("/var/lib/sbctl")
KEYS = STATE / "keys"
CUSTOM = KEYS / "custom/db/cachyos-eac-ca.crt"
PENDING = STATE / "cachyos-eac-enrollment.pending"
LOCK = Path("/run/lock/cachyos-eac-enrollment.lock")
HIERARCHIES = ("PK", "KEK", "db")


def require(condition, message):
    if not condition:
        raise RuntimeError(message)


def info(message):
    print(f"[cachyos-eac] {message}", flush=True)


def run(*args, **kwargs):
    return subprocess.run(args, check=True, **kwargs)


def cert_der(path):
    return run("openssl", "x509", "-in", str(path), "-outform", "DER",
               stdout=subprocess.PIPE).stdout


def parse_esl(data):
    """Parse an entire EFI_SIGNATURE_LIST stream, not efivarfs attributes.

    Return (type GUID, signature header, owner GUID, signature data) tuples.
    Unknown signature types are preserved, never interpreted as certificates.
    """
    result = []
    offset = 0
    while offset < len(data):
        require(len(data) - offset >= ESL_HEADER.size, "Truncated ESL header")
        kind, size, header_size, entry_size = ESL_HEADER.unpack_from(data, offset)
        require(ESL_HEADER.size <= size <= len(data) - offset,
                "Invalid ESL list size")
        require(header_size <= size - ESL_HEADER.size, "Invalid ESL header size")
        require(entry_size > 16, "Invalid ESL signature size")
        start = offset + ESL_HEADER.size + header_size
        end = offset + size
        require(end > start and (end - start) % entry_size == 0,
                "Invalid ESL entry alignment or empty list")
        header = data[offset + ESL_HEADER.size:start]
        require(kind != X509 or not header, "Unexpected X.509 signature header")
        for pos in range(start, end, entry_size):
            owner = data[pos:pos + 16]
            payload = data[pos + 16:pos + entry_size]
            result.append((kind, header, owner, payload))
        offset = end
    return result


def validate_certs(entries):
    # Validate X.509 entries, including those not matching our target.
    for payload in {e[3] for e in entries if e[0] == X509}:
        der = run("openssl", "x509", "-inform", "DER", "-outform", "DER",
                  input=payload, stdout=subprocess.PIPE).stdout
        require(der == payload, "Noncanonical or trailing X.509 data in ESL")
    return entries


def identity(entry):
    # Owner GUID is bookkeeping, not certificate identity.
    kind, header, _owner, payload = entry
    return (kind, header, payload)


def identities(entries):
    return Counter(map(identity, entries))


def cert_count(entries, der):
    return identities(entries)[(X509, b"", der)]


def efi_path(name):
    guid = IMAGE_DB if name in ("db", "dbx") else GLOBAL
    return EFI / f"{name}-{guid}"


def efi_data(name, allow_missing=False):
    try:
        raw = efi_path(name).read_bytes()
    except FileNotFoundError:
        if allow_missing:
            return b""
        raise
    require(len(raw) >= 4, f"Invalid efivarfs data for {name}")
    return raw[4:]


def flag(name):
    data = efi_data(name)
    require(data in (b"\x00", b"\x01"), f"Invalid EFI flag: {name}")
    return data == b"\x01"


def read_hierarchy(setup):
    result = {}
    for name in HIERARCHIES:
        data = efi_data(name, allow_missing=setup)
        require(setup or bool(data), f"Empty {name} outside Setup Mode")
        result[name] = validate_certs(parse_esl(data))
    require(not setup or not result["PK"], "Setup Mode with a populated PK")
    return result


def local_paths():
    return [KEYS / name / f"{name}.{ext}"
            for name in HIERARCHIES for ext in ("key", "pem")]


def exists(path):
    return os.path.lexists(path)


def local_certs():
    result = {}
    for name in HIERARCHIES:
        key = KEYS / name / f"{name}.key"
        cert = KEYS / name / f"{name}.pem"
        for path in (key, cert):
            st = path.lstat()
            require(stat.S_ISREG(st.st_mode) and st.st_uid == 0,
                    f"Not a regular root-owned file: {path}")
        require(not (key.stat().st_mode & 0o077), f"Private key permissions: {key}")
        pub = run("openssl", "pkey", "-in", str(key), "-passin", "pass:",
                  "-pubout", stdout=subprocess.PIPE).stdout
        cert_pub = run("openssl", "x509", "-in", str(cert), "-noout", "-pubkey",
                       stdout=subprocess.PIPE).stdout
        require(pub == cert_pub, f"Local {name} key/certificate mismatch")
        result[name] = cert_der(cert)
    return result


def custom_check(der):
    for name in ("db", "KEK"):
        directory = KEYS / "custom" / name
        if exists(directory):
            require(directory.is_dir() and not directory.is_symlink(),
                    f"Invalid custom certificate directory: {directory}")
            for path in directory.iterdir():
                require(path == CUSTOM and path.is_file() and not path.is_symlink(),
                        f"Unexpected custom certificate/file: {path}")
                require(cert_der(path) == der, f"Unexpected certificate in {path}")


def stage_custom(source, der):
    custom_check(der)
    if not exists(CUSTOM):
        CUSTOM.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
        with CUSTOM.open("xb") as out:
            out.write(source.read_bytes())
    require(cert_der(CUSTOM) == der, "Staged certificate differs")


def sbctl(config, *args, **kwargs):
    return run("sbctl", "--config", str(config), *args, **kwargs)


def enrollment_plan(config, flags):
    # sbctl's documented binary export shows the intended databases, not
    # its human-readable status. No firmware write occurs in export mode.
    with tempfile.TemporaryDirectory(prefix="eac-esl-") as tmp:
        sbctl(config, "enroll-keys", *flags, "--export=esl", cwd=tmp)
        return {name: validate_certs(parse_esl((Path(tmp) / f"{name}.esl").read_bytes()))
                for name in HIERARCHIES}


def check_append(before, planned, der):
    expected = identities(before) + Counter({(X509, b"", der): 1})
    require(identities(planned) == expected,
            "Append would add, remove, or duplicate unexpected db entries")
    require(not (Counter(before) - Counter(planned)),
            "Append would change an existing entry or its owner GUID")


def write_pending(operation):
    # Prevent repeated attempts after a failed or interrupted firmware write.
    with PENDING.open("x") as out:
        out.write(f"{operation}\nCA SHA256: {EXPECTED.hex()}\n")
        out.flush()
        os.fsync(out.fileno())
    sync_state_dir()


def sync_state_dir():
    fd = os.open(STATE, os.O_RDONLY | os.O_DIRECTORY)
    try:
        os.fsync(fd)
    finally:
        os.close(fd)


def provision(source, config, der, check_only):
    require(not exists(PENDING), f"Unresolved previous enrollment: {PENDING}")
    setup = flag("SetupMode")
    secure = flag("SecureBoot")
    require(not (setup and secure), "Inconsistent SetupMode/SecureBoot flags")

    info("Checking UEFI signature database...")
    before = read_hierarchy(setup)
    count = cert_count(before["db"], der)
    if count:
        noun = "copy" if count == 1 else "copies"
        info(f"Certificate found ({count} {noun}).")
    else:
        info("Certificate not found in UEFI db.")

    if secure and not setup:
        info("Secure Boot enabled; Setup Mode disabled.")
    elif setup:
        info("Secure Boot disabled; Setup Mode enabled.")
    else:
        info("Secure Boot disabled; Setup Mode disabled.")

    if count > 1:
        info("WARNING: duplicate CA entries already exist; not adding more")
    if not setup and count:
        info("No firmware changes necessary.")
        if not secure:
            info("Enable Secure Boot in firmware settings before using EAC.")
        return

    # Read-only checks before generating or staging any keys.
    custom_check(der)
    paths = local_paths()
    n = sum(exists(p) for p in paths)
    guid_exists = exists(STATE / "GUID")
    require((n == 0 and not guid_exists) or (n == len(paths) and guid_exists),
            "Incomplete local key hierarchy; refusing to regenerate keys")
    local = local_certs() if n else None

    if not setup:
        require(local is not None, "No local key hierarchy; enter Setup Mode or recover keys")
        require(cert_count(before["KEK"], local["KEK"]) > 0,
                "Local KEK is not authorized by firmware")
        require(cert_count(before["db"], local["db"]) > 0,
                "Local db certificate is not enrolled")
        flags = ["--append", "--partial=db", "--custom", "--ignore-immutable"]
    else:
        require(count <= 1, "Duplicate CA in Setup Mode; inspect firmware manually")
        flags = ["--microsoft", "--custom"]
        if efi_path("dbDefault").exists():
            vendor = Path("/sys/class/dmi/id/board_vendor").read_text().strip().lower()
            require(bool(vendor), "Cannot identify motherboard vendor")
            if "asus" not in vendor and "gigabyte" not in vendor:
                flags.append("--firmware-builtin")
            else:
                info("Skipping firmware-builtin per CachyOS ASUS/Gigabyte guidance")
        else:
            info("WARNING: no dbDefault; OEM-specific boot compatibility must be checked")

    if check_only:
        info("Check only: enrollment needed; no keys generated or firmware written.")
        return

    if local is None:
        info("Generating local PK, KEK and db keys")
        sbctl(config, "create-keys")
        local = local_certs()
    stage_custom(source, der)
    planned = enrollment_plan(config, flags)
    if setup:
        require(cert_count(planned["db"], der) == 1,
                "Initial plan does not contain exactly one CachyOS CA")
        for name in HIERARCHIES:
            require(cert_count(planned[name], local[name]) == 1,
                    f"Initial plan has incorrect local {name} certificate count")
            require(not (identities(before[name]) - identities(planned[name])),
                    f"Initial enrollment would discard existing {name} entries")
            require(all(n == 1 for n in identities(planned[name]).values()),
                    f"Duplicate entries in initial {name} plan")
        require(len(planned["PK"]) == 1, "Initial plan has multiple PK entries")
    else:
        check_append(before["db"], planned["db"], der)

    # Re-read immediately before writing; do not proceed if state changed.
    require(flag("SetupMode") == setup and flag("SecureBoot") == secure
            and read_hierarchy(setup) == before,
            "Firmware state changed during preflight")
    dbx_before = efi_data("dbx", allow_missing=True)
    operation = "initial enrollment" if setup else "db append"
    write_pending(operation)
    info(f"Applying {operation}; do not interrupt")
    sbctl(config, "enroll-keys", *flags)

    require(not flag("SetupMode"), "Firmware still in Setup Mode")
    after = read_hierarchy(False)
    require(cert_count(after["db"], der) == 1, "Unexpected enrolled CA count")
    require(efi_data("dbx", allow_missing=True) == dbx_before, "dbx unexpectedly changed")
    if setup:
        for name in HIERARCHIES:
            require(identities(after[name]) == identities(planned[name]),
                    f"Firmware {name} differs from the approved plan")
    else:
        check_append(before["db"], after["db"], der)
        for name in ("PK", "KEK"):
            require(after[name] == before[name], f"Firmware {name} unexpectedly changed")
    require(not secure or flag("SecureBoot"), "Secure Boot enforcement unexpectedly disabled")
    PENDING.unlink()
    sync_state_dir()
    info("Enrollment verified successfully")
    if not flag("SecureBoot"):
        info("Enable Secure Boot in firmware settings before using EAC.")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("certificate", type=Path)
    parser.add_argument("sbctl_config", type=Path)
    parser.add_argument("--check-only", action="store_true")
    parser.add_argument("--certificate-only", action="store_true")
    args = parser.parse_args()
    os.umask(0o077)
    info("Checking CachyOS CA certificate...")
    der = cert_der(args.certificate)
    require(hashlib.sha256(der).digest() == EXPECTED, "CachyOS CA fingerprint mismatch")
    info("SHA-256 fingerprint verified.")
    if args.certificate_only:
        return
    require(os.geteuid() == 0, "Root required")
    fs = run("stat", "-f", "-c", "%T", str(EFI), stdout=subprocess.PIPE, text=True)
    require(fs.stdout.strip() == "efivarfs", "UEFI variable filesystem is not mounted")
    LOCK.parent.mkdir(mode=0o755, parents=True, exist_ok=True)
    fd = os.open(LOCK, os.O_CREAT | os.O_RDWR | os.O_NOFOLLOW, 0o600)
    with os.fdopen(fd, "rb") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        provision(args.certificate, args.sbctl_config, der, args.check_only)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, RuntimeError, subprocess.SubprocessError) as exc:
        print(f"[cachyos-eac] ERROR: {exc}", file=sys.stderr, flush=True)
        sys.exit(1)
