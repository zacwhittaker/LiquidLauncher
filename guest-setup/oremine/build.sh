#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
if [ "$#" -ne 4 ]; then
  echo "Usage: JAVA_HOME=/path/to/jdk25 bash build.sh MINECRAFT_JAR FABRIC_LOADER_JAR FABRIC_API_JAR BARITONE_JAR" >&2
  exit 2
fi
minecraft=$1 loader=$2 fabric_api=$3 baritone=$4
javac=${JAVA_HOME:+$JAVA_HOME/bin/}javac
java=${JAVA_HOME:+$JAVA_HOME/bin/}java
jar=${JAVA_HOME:+$JAVA_HOME/bin/}jar
classpath_separator=:
case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) classpath_separator=';' ;; esac
build_dir=$(mktemp -d)
trap 'rm -rf -- "$build_dir"' EXIT
mkdir -p "$build_dir/classes" "$build_dir/test" dist
lifecycle=META-INF/jars/fabric-lifecycle-events-v1-4.1.9+ffef5f675d.jar
api_base=$(unzip -Z1 "$fabric_api" | grep -E '^META-INF/jars/fabric-api-base-[^/]+\.jar$')
unzip -p "$fabric_api" "$lifecycle" > "$build_dir/lifecycle.jar"
unzip -p "$fabric_api" "$api_base" > "$build_dir/api-base.jar"
sep=$classpath_separator
cp="$minecraft$sep$loader$sep$baritone$sep$build_dir/lifecycle.jar$sep$build_dir/api-base.jar"
"$javac" --release 25 -encoding UTF-8 -cp "$cp" -d "$build_dir/classes" src/main/java/uk/whittaker/oremine/*.java
"$javac" --release 25 -encoding UTF-8 -cp "$build_dir/classes" -d "$build_dir/test" tests/OreTargetsTest.java
"$java" -cp "$build_dir/classes$sep$build_dir/test" uk.whittaker.oremine.OreTargetsTest
"$jar" --create --file dist/OreMine-26.3.jar -C "$build_dir/classes" . -C src/main/resources fabric.mod.json
