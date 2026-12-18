# The aqua proxy checks AQUA_POLICY_CONFIG on every run, and a repository's
# .envrc can replace it with a policy that rejects this profile's local
# registry, which fails every rustc call. The real binary skips that check.
# Only when the binary exists: cargo fails if RUSTC_WRAPPER names a missing command.
kache_bin=$(aqua which kache 2>/dev/null)
if [[ -x $kache_bin ]]; then
    export RUSTC_WRAPPER=$kache_bin
    # kache reads a single config file, and a .kache.toml in a repository would
    # otherwise replace this one, together with its local_only setting.
    export KACHE_CONFIG=$XDG_CONFIG_HOME/kache/config.toml
fi
unset kache_bin
