#!/usr/bin/env bash
# Builds a standalone town server for Linux x64: dist/Plumbob-Town-Server-Linux-x64.zip
# It needs neither .NET nor the game on the computer that runs it.
#   tools/package_town_server.sh [VERSION]
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
# The server has to match the client, so the client decides the version.
version="${1:-$(sed -n 's:.*<Version>\(.*\)</Version>.*:\1:p' "$root/native/SimsSDL/SimsSDL.csproj" | head -1)}"
dist="$root/dist"
stage_root="$root/.package-staging/town-server"
stage="$stage_root/plumbob-town-server"
zip_path="$dist/Plumbob-Town-Server-Linux-x64.zip"

rm -rf "$stage_root"
mkdir -p "$stage" "$dist"

dotnet publish "$root/native/SimsTownServer/SimsTownServer.csproj" -c Release -r linux-x64 --self-contained true \
  -p:Version="$version" -p:InformationalVersion="$version" -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=false \
  -p:EnableCompressionInSingleFile=true -p:NuGetAudit=false -p:DebugType=None -p:DebugSymbols=false \
  -p:Deterministic=true -p:PathMap="$root=/src" -nologo -o "$stage"

find "$stage" -type f \( -name '*.pdb' -o -name 'web.config' -o -name '*.staticwebassets.*' \) -delete
cp "$root/LICENSE" "$root/NOTICE.md" "$root/TOWN_SERVER.md" "$stage/"
cat > "$stage/MODIFIED.txt" <<EOF2
This is a modified version of Plumbob Engine $version, changed to add shared towns.
It is based on Plumbob Engine by testinglol and contributors: https://github.com/testinglol/plumbob-engine
It is covered by the same license. If you pass it on, you have to offer its source code too.
EOF2
chmod 755 "$stage/SimsTownServer"
"$stage/SimsTownServer" --version | grep -qF "$version (protocol" || { echo "error: the built server doesn't run or has the wrong version" >&2; exit 1; }

rm -f "$zip_path"
python3 - "$stage" "$zip_path" <<'PY'
import pathlib, sys, zipfile

stage, zip_path = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
with zipfile.ZipFile(zip_path, "w", compression=zipfile.ZIP_DEFLATED) as archive:
    for item in sorted(path for path in stage.rglob("*") if path.is_file()):
        info = zipfile.ZipInfo.from_file(item, arcname=item.relative_to(stage.parent).as_posix())
        info.external_attr = (0o100000 | (0o755 if item.name == "SimsTownServer" else 0o644)) << 16
        archive.writestr(info, item.read_bytes(), compress_type=zipfile.ZIP_DEFLATED)
PY
rm -rf "$stage_root"
echo "Built $zip_path ($version)"
