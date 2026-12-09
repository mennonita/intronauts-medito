"""Revisa o aplica los identificadores de Identity.xcconfig."""

import argparse
import plistlib
import re
import stat
import sys
from pathlib import Path
from tempfile import NamedTemporaryFile
from xml.parsers.expat import ExpatError


CONFIG = "ios/Flutter/Identity.xcconfig"
PROJECT = "ios/Runner.xcodeproj/project.pbxproj"
EXPORT_OPTIONS = "ios/exportOptions.plist"
TEAM_ROLE = "DEVELOPMENT_TEAM_ID"
SIGNING_PLACEHOLDER = re.compile(r"\$[({]|<[^>]*>|\b(?:TODO|TBD|CHANGEME|PLACEHOLDER)\b", re.IGNORECASE)
KEYCHAIN_PREFIX = "$(AppIdentifierPrefix)"
TARGET_ROLES = {
    "Runner": "APP_BUNDLE_ID",
    "Runner copy": "APP_BUNDLE_ID",
    "MeditoWidgetExtension": "WIDGET_BUNDLE_ID",
    "RunnerTests": "TESTS_BUNDLE_ID",
}
CONFIG_FORMATS = {
    "APP_BUNDLE_ID": r"[A-Za-z0-9.-]+",
    "WIDGET_BUNDLE_ID": r"[A-Za-z0-9.-]+",
    "TESTS_BUNDLE_ID": r"[A-Za-z0-9.-]+",
    TEAM_ROLE: r"[A-Z0-9]{10}",
    "APP_GROUP_ID": r"group\.[A-Za-z0-9.-]+",
    "ASSOCIATED_DOMAIN": r"[A-Za-z0-9.-]+",
    "MERCHANT_ID": r"merchant\.[A-Za-z0-9.-]+",
}

CONFIG_LIST = re.compile(
    r'/\* Build configuration list for PBXNativeTarget "([^"]+)" \*/\s*=\s*\{'
    r"\s*isa = XCConfigurationList;\s*buildConfigurations = \(([^)]*)\);"
)
CONFIG_ID = re.compile(r"(?m)^[ \t]*([A-F0-9]{24})\b")
CONFIG_BLOCK = re.compile(
    r"(?m)^(?P<indent>[ \t]*)(?P<id>[A-F0-9]{24})[^\r\n]*=\s*\{"
    r"\s*isa = XCBuildConfiguration;(?P<body>[\s\S]*?)^(?P=indent)\};"
)
PROJECT_SETTING = re.compile(
    r'(?m)^[ \t]*(?P<setting>PRODUCT_BUNDLE_IDENTIFIER|DEVELOPMENT_TEAM)[ \t]*'
    r'=[ \t]*(?P<quote>"?)(?P<value>[^";\s]*)(?P=quote)[ \t]*;'
)

APP_GROUP = r"(?:group\.[^<\r\n]*|\$\(APP_GROUP_ID\))"
APPLINKS = r"applinks:[^<\r\n]*"
RUNNER_ENTITLEMENTS = {
    "APP_GROUP_ID": APP_GROUP,
    "ASSOCIATED_DOMAIN": APPLINKS,
    "MERCHANT_ID": r"(?:merchant\.[^<\r\n]*|\$\(APP_MERCHANT_ID\))",
    "KEYCHAIN_GROUP": re.escape(KEYCHAIN_PREFIX) + r"[^<\r\n]*",
}


def plist_patterns(values):
    return {
        role: re.compile(rf"(?m)^[ \t]*<string>(?P<value>{value})</string>")
        for role, value in values.items()
    }


WIDGET_ENTITLEMENTS = plist_patterns({"APP_GROUP_ID": APP_GROUP})
SWIFT_APP_GROUP = re.compile(
    r'(?m)^[ \t]*(?:private[ \t]+)?let[ \t]+appGroupId[ \t]*=[ \t]*"(?P<value>[^"\r\n]*)"'
)
DART_APP_GROUP = re.compile(
    r"(?m)^[ \t]*static const String _appGroupId[ \t]*=[ \t]*'(?P<value>[^'\r\n]*)'"
)
FILE_PATTERNS = {
    "ios/Runner/Runner.entitlements": plist_patterns(RUNNER_ENTITLEMENTS),
    "ios/Runner/RunnerRelease.entitlements": plist_patterns(RUNNER_ENTITLEMENTS),
    "ios/Runner/Info.plist": plist_patterns({"ASSOCIATED_DOMAIN": APPLINKS}),
    "ios/MeditoWidget/Info.plist": WIDGET_ENTITLEMENTS,
    "ios/MeditoWidget/MeditoWidgetExtension.entitlements": WIDGET_ENTITLEMENTS,
    "ios/MeditoWidget/MeditoWidgetExtensionRelease.entitlements": WIDGET_ENTITLEMENTS,
}

BRAND_CONFIGS = {
    "casa-tibet": "ios/Flutter/BrandCasaTibet.xcconfig",
    "intronauts": "ios/Flutter/BrandIntronauts.xcconfig",
}


def _load_xcconfig(path, seen=None):
    seen = set() if seen is None else seen
    resolved = path.resolve()
    if resolved in seen:
        return {}
    seen.add(resolved)
    raw = {}
    for line_number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        stripped = line.split("//", 1)[0].strip()
        if not stripped:
            continue
        inc = re.fullmatch(r'#include\??\s+"([^"]+)"', stripped)
        if inc:
            target = (path.parent / inc.group(1)).resolve()
            if target.exists():
                raw.update(_load_xcconfig(target, seen))
            continue
        key, sep, value = stripped.partition("=")
        if not sep:
            raise ValueError(f"{path}:{line_number}: línea inválida en xcconfig.")
        raw[key.strip()] = value.strip()
    return raw


def _expand_vars(value, env):
    def repl(match):
        name = match.group(1)
        return env.get(name, match.group(0))
    for _ in range(5):
        updated = re.sub(r"\$\(([A-Za-z0-9_]+)\)", repl, value)
        if updated == value:
            break
        value = updated
    return value


def read_identity(root, brand=None):
    raw = {}
    if brand is not None:
        if brand not in BRAND_CONFIGS:
            raise ValueError(f"Marca desconocida: {brand}. Usa casa-tibet o intronauts.")
        raw.update(_load_xcconfig(root / BRAND_CONFIGS[brand]))
    config_raw = _load_xcconfig(root / CONFIG)
    for key, value in config_raw.items():
        if brand is not None and key in raw:
            continue
        raw[key] = value

    expanded = {k: _expand_vars(v, raw) for k, v in raw.items()}
    values = {}
    for key, pattern in CONFIG_FORMATS.items():
        val = expanded.get(key)
        if key == TEAM_ROLE and not val:
            continue
        if not val or not re.fullmatch(pattern, val):
            raise ValueError(f"{CONFIG}: asignación inválida o faltante para {key} ({val!r}).")
        values[key] = val

    required_keys = set(CONFIG_FORMATS.keys()) - {TEAM_ROLE}
    if missing := required_keys - values.keys():
        raise ValueError(f"{CONFIG}: faltan {', '.join(sorted(missing))}.")

    values["KEYCHAIN_GROUP"] = KEYCHAIN_PREFIX + values["APP_BUNDLE_ID"]
    values["ASSOCIATED_DOMAIN"] = "applinks:" + values["ASSOCIATED_DOMAIN"]
    # Conserva variables crudas para validar expansiones $(VAR) en Xcode y entitlements.
    values["_RAW_VARS"] = expanded
    return values


def project_occurrences(source):
    # El destino distingue cada valor actual, incluso si cambia su sufijo.
    configuration_targets = {}
    for target, configurations in CONFIG_LIST.findall(source):
        for config_id in CONFIG_ID.findall(configurations):
            configuration_targets[config_id] = target

    occurrences = []
    for block in CONFIG_BLOCK.finditer(source):
        for match in PROJECT_SETTING.finditer(source, *block.span("body")):
            role = TEAM_ROLE
            if match["setting"] == "PRODUCT_BUNDLE_IDENTIFIER":
                role = TARGET_ROLES.get(configuration_targets.get(block["id"]))
                if role is None:
                    line = source.count("\n", 0, match.start()) + 1
                    raise ValueError(f"{PROJECT}:{line}: destino desconocido para el identificador.")
            occurrences.append((role, match))

    if len(occurrences) != sum(1 for _ in PROJECT_SETTING.finditer(source)):
        raise ValueError(f"{PROJECT}: hay identificadores fuera de una configuración reconocida.")
    return occurrences


def find_occurrences(path, source):
    if path == PROJECT:
        required = set(TARGET_ROLES.values()) | {TEAM_ROLE}
        occurrences = project_occurrences(source)
    else:
        patterns = FILE_PATTERNS[path]
        required = set(patterns)
        occurrences = [
            (role, match)
            for role, pattern in patterns.items()
            for match in pattern.finditer(source)
        ]

    if missing := required - {role for role, _ in occurrences}:
        raise ValueError(f"{path}: faltan apariciones de {', '.join(sorted(missing))}.")
    return sorted(occurrences, key=lambda occurrence: occurrence[1].start("value"))


def replace_file(path, source):
    # Conserva los permisos y evita dejar el archivo a medias.
    mode = stat.S_IMODE(path.stat().st_mode)
    with NamedTemporaryFile(dir=path.parent, delete=False) as output:
        temporary = Path(output.name)
        try:
            output.write(source.encode("utf-8"))
            output.close()
            temporary.chmod(mode)
            temporary.replace(path)
        finally:
            temporary.unlink(missing_ok=True)


def check_export_options(root, identity):
    try:
        options = plistlib.loads((root / EXPORT_OPTIONS).read_bytes())
    except (plistlib.InvalidFileException, ExpatError) as error:
        raise ValueError(f"{EXPORT_OPTIONS}: el plist no es válido.") from error
    if not isinstance(options, dict):
        raise ValueError(f"{EXPORT_OPTIONS}: se esperaba un diccionario.")

    expected_team = identity[TEAM_ROLE]
    team = options.get("teamID")
    certificate = options.get("signingCertificate")
    profiles = options.get("provisioningProfiles")
    errors = []

    print(f"{EXPORT_OPTIONS}:teamID {TEAM_ROLE} {team}")
    if team != expected_team:
        errors.append(f"teamID debe coincidir con {TEAM_ROLE} ({expected_team}).")

    print(f"{EXPORT_OPTIONS}:signingCertificate SIGNING_CERTIFICATE {certificate}")
    if (
        not isinstance(certificate, str)
        or not re.fullmatch(rf"(?:Apple|iPhone) Distribution: \S.* \({expected_team}\)", certificate)
        or SIGNING_PLACEHOLDER.search(certificate)
    ):
        errors.append(f"signingCertificate debe indicar un certificado de distribución del equipo {expected_team}.")

    expected_bundles = {identity["APP_BUNDLE_ID"], identity["WIDGET_BUNDLE_ID"]}
    if not isinstance(profiles, dict):
        errors.append("provisioningProfiles debe ser un diccionario de perfiles.")
        profiles = {}
    if profiles.keys() != expected_bundles:
        errors.append(f"provisioningProfiles debe contener los perfiles de {', '.join(sorted(expected_bundles))}.")
    for bundle, profile in sorted(profiles.items()):
        print(f"{EXPORT_OPTIONS}:provisioningProfiles.{bundle} PROVISIONING_PROFILE {profile}")
        if (
            not isinstance(profile, str)
            or not profile.strip()
            or SIGNING_PLACEHOLDER.search(profile)
        ):
            errors.append(f"provisioningProfiles.{bundle} debe indicar el nombre o UUID del perfil.")
        elif profile.startswith("match AppStore ") and profile != f"match AppStore {bundle}":
            errors.append(f"provisioningProfiles.{bundle} apunta a otro identificador de app.")

    for error in errors:
        print(f"{EXPORT_OPTIONS}: {error}", file=sys.stderr)
    return bool(errors)


def sync_identity(root, apply, brand=None):
    identity = read_identity(root, brand=brand)
    updates = {}
    changed = 0
    raw_vars = identity.get("_RAW_VARS", {})
    # Revisa todos los archivos antes de escribir. Conserva sus saltos de línea.
    for path in (PROJECT, *FILE_PATTERNS):
        source = (root / path).read_bytes().decode("utf-8")
        replacements = []
        for role, match in find_occurrences(path, source):
            if role not in identity or role.startswith("_"):
                continue
            start, end = match.span("value")
            current = match["value"]
            if not apply:
                line = source.count("\n", 0, start) + 1
                print(f"{path}:{line} {role} {current}")
            # Expande variables Xcode $(VAR) contra la configuración de la marca;
            # cualquier variable inexistente o distinta al valor esperado falla la validación.
            resolved = _expand_vars(current, raw_vars)
            if resolved != identity[role]:
                replacements.append((start, end, identity[role]))

        if replacements:
            changed += len(replacements)
            if apply:
                for start, end, value in reversed(replacements):
                    source = source[:start] + value + source[end:]
                updates[path] = source

    if apply:
        for path, source in updates.items():
            replace_file(root / path, source)
        print(f"Apariciones actualizadas: {changed}. Archivos modificados: {len(updates)}.")
        return 0
    export_mismatch = False
    if TEAM_ROLE in identity and (root / EXPORT_OPTIONS).exists():
        export_mismatch = check_export_options(root, identity)
    return int(changed != 0 or export_mismatch)


class SpanishParser(argparse.ArgumentParser):
    def error(self, message):
        self.exit(2, "Argumentos inválidos. Usa --help para ver las opciones.\n")


def main():
    parser = SpanishParser(
        add_help=False,
        usage=argparse.SUPPRESS,
        description="Revisa o aplica los identificadores de Identity.xcconfig.",
    )
    options = parser.add_argument_group("Opciones")
    mode = options.add_mutually_exclusive_group()
    mode.add_argument("--check", action="store_true", help="Revisa los valores. Es la opción predeterminada.")
    mode.add_argument("--apply", action="store_true", help="Aplica los valores al proyecto.")
    options.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1],
                         metavar="DIRECTORIO", help="Usa este directorio como raíz del proyecto.")
    options.add_argument("--brand", choices=sorted(BRAND_CONFIGS), default=None,
                         help="Valida la identidad de una marca específica (casa-tibet o intronauts).")
    options.add_argument("-h", "--help", action="help", help="Muestra esta ayuda.")
    args = parser.parse_args()
    try:
        return sync_identity(args.root, args.apply, brand=args.brand)
    except OSError as error:
        print(f"No se pudo acceder a {error.filename or 'un archivo'} (error {error.errno}).", file=sys.stderr)
    except UnicodeError:
        print("Un archivo del proyecto contiene texto que no está en UTF-8.", file=sys.stderr)
    except ValueError as error:
        print(error, file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main())
