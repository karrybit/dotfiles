# sandbox-cache-dirs

Claude Code の sandbox の中のコマンドが使う道具の cache を、sandbox 専用の場所に向ける。
`bin/export-cache-dirs` は SessionStart hook として動き、`CLAUDE_ENV_FILE` に `export`
の行を足す。Claude Code は Bash のコマンドごとにそのファイルを評価してからコマンドを
走らせる。

| 道具 | 変数 | sandbox の中の場所 |
| --- | --- | --- |
| Go | `GOMODCACHE` | `$TMPDIR/go-mod` |
| Go | `GOCACHE` | `$TMPDIR/go-build` |
| cargo | `CARGO_HOME` | `$TMPDIR/cargo` |
| golangci-lint | `GOLANGCI_LINT_CACHE` | `$TMPDIR/golangci-lint` |

project の `.claude/settings.json` が SessionStart hook を登録しているときは、どの変数も
`export` しない。シェルの `GOMODCACHE`・`GOCACHE`・`CARGO_HOME` のうち、そのコマンドが
書けない場所を指すものだけを `unset` し、置き場所は project の hook に任せる。

## 設計判断

- **sandbox の外と cache を共有しない。** go は module cache のファイルを使うたびに
  再ハッシュせず、ダウンロードのときに記録したハッシュだけを `go.sum` と照合する
  （<https://go.dev/ref/mod> の「Authenticating modules」）。sandbox の中から書ける
  cache を外の go が読むと、sandbox の中のプロセスが外で build され実行されるものを
  変えられる。そこで、ホームの Go の cache（`~/.cache/go/mod`、`~/.cache/go-build`）を
  sandbox の `allowWrite` に入れず、sandbox の中は別の cache を使う。
- **置き場所は `$TMPDIR`。** Claude Code の sandbox の `$TMPDIR` はユーザーごとに 1 つ
  なので、worktree とセッションを越えて同じ cache になり、`allowWrite` も要らない。
  行の `$TMPDIR` は展開せずに書く。sandbox の外で動くコマンドは shell の `$TMPDIR`
  （macOS では `/var/folders/...`）を見るので、外の cache とも sandbox の cache とも
  別の場所になる。`$TMPDIR` が無いコマンドでは何も `export` せず、道具の既定の場所を
  使う。`/tmp` の決まった名前に落とすと、ほかのユーザーが先に作れる場所になる。
- **cargo は `CARGO_HOME` ごと向ける。** registry と git の cache だけを動かす変数や
  設定は無く、cache は `CARGO_HOME` の下の `registry/` と `git/` にある
  （<https://doc.rust-lang.org/cargo/guide/cargo-home.html>）。`CARGO_HOME` にはほかに
  `bin/`、`config.toml`、`credentials.toml` がある。向けた先は空なので、sandbox の
  中の cargo はホームの `config.toml` と認証情報を読まず、`cargo install` の出力も
  `$TMPDIR/cargo/bin` に入る。`PATH` は変えないので、`cargo` と `rustup` の実体は
  ホームの `bin/` のままである。toolchain は `RUSTUP_HOME` にあり、`CARGO_HOME` とは
  独立しているので、`RUSTUP_HOME` は変えない。
- **golangci-lint は専用の変数で向ける。** cache は既定で `os.UserCacheDir()` の下の
  `golangci-lint` で、`GOLANGCI_LINT_CACHE` が空でなければそれが優先される。値は
  絶対パスか `off` で、相対パスだと cache が無効になる
  （<https://golangci-lint.run/docs/configuration/cli/>、v2.16.0 の
  `internal/go/cache/default.go` の 80 行目 `os.UserCacheDir()`、88 行目
  `os.Getenv(envGolangciLintCache)`、93 行目の絶対パスか `off` かの判定）。macOS の
  `os.UserCacheDir` は `XDG_CACHE_HOME` を読まず `$HOME/Library/Caches` を返す
  （`go doc os.UserCacheDir`）ので、`XDG_CACHE_HOME` 1 つに寄せても macOS の
  golangci-lint の cache は動かない。そこで Go や cargo と同じく道具ごとの変数を使う。
  `$TMPDIR` は絶対パスである。
- **環境を自分で整える project には値を渡さない。** 個人の SessionStart hook の行は
  project の hook の行より先に評価される。project の hook が「環境にある値は開発者の
  選んだものとして残す」と、ここで `export` した値が project の決めた場所に勝ち、
  project の手順の結果が個人の設定で変わる。そこで、project の共有の設定が
  SessionStart hook を登録していれば、その project が環境を整えるものとみなし、何も
  `export` しない。ただし、シェルの値（zshenv の `GOCACHE` など）も
  同じく残されるので、sandbox の中で書けない場所を指すものは `unset` し、project の
  hook がその道具の既定か自分の場所を選べるようにする。sandbox の外では書けるので、
  シェルと同じ場所のままになる。
- **1 つの hook に道具ごとの行を並べる。** 道具を足すときは heredoc に行を足す。
- 依存: bash と jq。jq が無いと project の hook の有無を判定できず、どの project でも
  `$TMPDIR` に向ける。

## 既知の限界

macOS の `/usr/libexec/tmp_cleaner` は毎日、`/tmp` の下で atime・mtime・ctime の
すべてが 3 日より古いファイルを 1 つずつ消す。

- `GOCACHE` は go が使うたびに mtime を更新し、出力の無い entry を cache の miss と
  して扱うので、消えても作り直すだけである。
- `GOMODCACHE` では、build に入らない package のファイルが 3 日で消える。go は
  module のディレクトリと `.partial`・`.ziphash` の有無だけで展開済みと判断するので、
  欠けたファイルに気づかない。あとでその package を import すると、build がファイルの
  不足で失敗する。`go mod verify` で欠けた module が分かり、`go clean -modcache` で
  直る。

## 動作確認

```sh
env_file=$(mktemp)
CLAUDE_ENV_FILE="$env_file" ~/.local/share/agents/scripts/sandbox-cache-dirs/bin/export-cache-dirs
cat "$env_file"
bash -c ". '$env_file'; go env GOMODCACHE GOCACHE; printenv CARGO_HOME GOLANGCI_LINT_CACHE"
```

`cat` は `$TMPDIR` を展開しないままの `export` の行を出し、`go env` と `printenv` は
`$TMPDIR` を展開した場所を出す。`TMPDIR` を空にして読み込むと、`go env` は既定の場所を出し、
`CARGO_HOME` と `GOLANGCI_LINT_CACHE` は設定されないままである。`CLAUDE_ENV_FILE` を
渡さないと、何も書かずに `exit 0` で終わる。`.claude/settings.json` に SessionStart hook の
ある directory を `CLAUDE_PROJECT_DIR` に渡すと、`cat` は `unset` の 3 行だけを出す。
