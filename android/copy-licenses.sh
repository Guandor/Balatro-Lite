#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
project="${1:?Expected the prepared LÖVE Android directory}"
jni="$project/love/src/jni"
licenses="$project/app/src/main/assets/licenses"
mkdir -p "$licenses"

cp "$repo_root/LICENSE" "$licenses/LICENSE.Balatro-Lite.txt"
cp "$repo_root/THIRD_PARTY_NOTICES.txt" "$licenses/"

# Take the runtime notices from the same checkout as the libraries.
cp "$project/license.txt" "$licenses/LICENSE.love-android.txt"
cp "$jni/SDL2/LICENSE.txt" "$licenses/LICENSE.SDL2.txt"
cp "$jni/LuaJIT-2.1/COPYRIGHT" "$licenses/LICENSE.LuaJIT.txt"
cp "$jni/freetype2/docs/FTL.TXT" "$licenses/LICENSE.FreeType.txt"
cp "$jni/oboe/LICENSE" "$licenses/LICENSE.Apache-2.0.txt"
cp "$jni/libtheora-1.2.0alpha1/LICENSE" "$licenses/NOTICE.libtheora.txt"
for library in libmodplug-0.8.8.4 libogg-1.3.2 libtheora-1.2.0alpha1 libvorbis-1.3.5 mpg123-1.17.0 openal-soft; do
  cp "$jni/$library/COPYING" "$licenses/LICENSE.${library%%-[0-9]*}.txt"
done
