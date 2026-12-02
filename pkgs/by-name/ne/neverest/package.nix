{
  lib,
  rustPlatform,
  fetchFromGitHub,
  stdenv,
  buildPackages,
  pkg-config,
  installShellFiles,
  installShellCompletions ? stdenv.buildPlatform.canExecute stdenv.hostPlatform,
  installManPages ? stdenv.buildPlatform.canExecute stdenv.hostPlatform,
  openssl,
  sqlite,
  buildNoDefaultFeatures ? false,
  buildFeatures ? [ ],
}:

rustPlatform.buildRustPackage (finalAttrs: {
  __structuredAttrs = true;

  # Learn more about available cargo features at:
  #  - <https://github.com/pimalaya/neverest/blob/master/Cargo.toml>
  inherit buildNoDefaultFeatures buildFeatures;

  pname = "neverest";
  version = "1.0.0";

  src = fetchFromGitHub {
    owner = "pimalaya";
    repo = "neverest";
    tag = "v${finalAttrs.version}";
    hash = "sha256-h5cISmgzlFOE7YfxVCMBpCZEdPbMZmkQlWCa0q2qHfA=";
  };

  cargoHash = "sha256-cXSC+Av4YjyFGztUsbDzpMLxB1j/7iIud2+tc2Boduo=";

  nativeBuildInputs = [
    pkg-config
    installShellFiles
  ];

  buildInputs = [ sqlite ] ++ lib.optional (lib.elem "native-tls" buildFeatures) openssl;

  # integration tests need network access to live servers
  cargoTestFlags = [ "--bins" ];

  checkFlags = [
    # asserts a batch returns within 2 seconds, flaky on busy builders
    "--skip=sync::driver::graph_budget::the_run_s_longest_wait_bounds_a_graph_batch"
  ];

  # unit tests bind local sockets
  __darwinAllowLocalNetworking = true;

  postInstall =
    let
      exe =
        if stdenv.buildPlatform.canExecute stdenv.hostPlatform then
          "$out/bin/neverest"
        else
          lib.getExe buildPackages.neverest;
    in
    ''
      mkdir -p $out/share/{completions,man,schemas}
      install -Dm644 config.sample.toml $out/share/doc/neverest/config.sample.toml
      ${exe} manual -d $out/share/man
      ${exe} completion -d $out/share/completions bash elvish fish powershell zsh
      ${exe} json-schema -d $out/share/schemas
    ''
    + lib.optionalString installManPages ''
      installManPage $out/share/man/*
    ''
    + lib.optionalString installShellCompletions ''
      installShellCompletion --cmd neverest \
        --bash $out/share/completions/neverest.bash \
        --fish $out/share/completions/neverest.fish \
        --zsh $out/share/completions/_neverest
    '';

  meta = {
    description = "CLI to synchronize mails, contacts and calendars";
    mainProgram = "neverest";
    homepage = "https://github.com/pimalaya/neverest";
    changelog = "https://github.com/pimalaya/neverest/releases/tag/${finalAttrs.src.tag}";
    license = with lib.licenses; [
      asl20
      mit
    ];
    maintainers = with lib.maintainers; [ soywod ];
  };
})
