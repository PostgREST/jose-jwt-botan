{ cabal-install, checkedShellScript, coreutils, python3Packages, withTools, writers }:
let
  mergeMonitorResults = writers.writePython3 "postgrest-merge-monitor-results" {
    libraries = with python3Packages; [ pandas tabulate ];
  } (builtins.readFile ./merge_monitor_result.py);
in
checkedShellScript {
  name = "postgrest-loadtest-jwt";
  docs = "Loadtest JWT verification with the local jose-jwt library";
  workingDir = "/";
  redirectTixFiles = false;
  withPath = [ coreutils ];
}
''
  tmpdir=$(mktemp -d)
  trap 'rm -rf "$tmpdir"' EXIT
  output="$tmpdir/report.md"

  ${cabal-install}/bin/cabal v2-build -v0 -f-dev --enable-benchmarks bench:loadtest-jwt
  benchmark=$(${cabal-install}/bin/cabal list-bin -f-dev --enable-benchmarks bench:loadtest-jwt)

  printf "## JWT Verification Loadtest\n\n" >> "$output"

  for algorithm in HS256 HS384 HS512 RS256 RS384 RS512 ES256 ES384 ES512 Ed25519 Ed448; do
    ${withTools.withMonitor} --subseconds "$tmpdir/$algorithm.csv" \
      "$benchmark" --algorithm "$algorithm" +RTS -N1 -RTS >> "$output"
  done

  printf "\n## CPU/MEM usage\n\n" >> "$output"
  printf '%s\n' "$tmpdir"/*.csv | ${mergeMonitorResults} >> "$output"
  cat "$output"
''
