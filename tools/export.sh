#!/bin/bash
# Builds the Linux and Windows zips for testers. Set GODOT to the Godot 4.6 binary.
set -e
cd "$(dirname "$0")/.."
godot=${GODOT:-godot}
version=$(sed -n 's/^config\/version="\(.*\)"$/\1/p' project.godot)
mkdir -p build/linux build/windows
touch build/.gdignore
"$godot" --headless --path . --import
for system in Linux Windows; do
	folder=build/${system,,}
	"$godot" --headless --path . --export-release "$system"
	cp tools/tester_readme.txt "$folder/README.txt"
	cp LICENSE tools/THIRD_PARTY_LICENSES.txt "$folder/"
	zip="build/cosmic-platformer-$version-${system,,}.zip"
	rm -f "$zip"
	(cd "$folder" && zip -q "../../$zip" cosmic-platformer.* README.txt LICENSE THIRD_PARTY_LICENSES.txt)
	echo "$zip"
done
(cd build && sha256sum "cosmic-platformer-$version"-*.zip | tee SHA256SUMS.txt)
