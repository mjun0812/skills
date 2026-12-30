# skills

[English](README.md)

My [Agent Skills](https://agentskills.io).

## Installation

- Claude CodeとCodexのpluginでは、`mjun0812/skills`をmarketplaceとして登録し、`mjun-skills`に含まれる全スキルをまとめてインストールする。
- 個別のスキルを選ぶ場合は`npx skills`か`gh skill`を使う。`apm`の動作は対象のエージェントによって異なる。

5つのinstall方法の詳細な比較は [docs/skill-distribution-comparison.md](docs/skill-distribution-comparison.md) を参照。

### Claude Code plugin

```bash
# in session
/plugin marketplace add mjun0812/skills
/plugin install mjun-skills@mjun
# cli
claude plugin marketplace add mjun0812/skills
claude plugin install mjun-skills@mjun
# update
claude plugin update mjun-skills@mjun
```

### Codex plugin

```bash
codex plugin marketplace add mjun0812/skills
codex plugin add mjun-skills@mjun
codex plugin marketplace upgrade mjun
codex plugin remove mjun-skills@mjun
```

### npx skills

```bash
# Select skills and target agents interactively
npx skills add mjun0812/skills

# Install all skills
npx skills add mjun0812/skills --all
# Install specific skills
npx skills add mjun0812/skills --skill git-commit --skill github-pr-create
npx skills add mjun0812/skills --skill git-commit -a claude-code -y

# Install to the user global scope instead of the project
npx skills add mjun0812/skills --skill git-commit -g

# Update (uses skills-lock.json)
npx skills update
```

### gh skill

```bash
gh skill install mjun0812/skills

# Install all skills
gh skill install mjun0812/skills --all
# Install a specific skill with target agent and scope
gh skill install mjun0812/skills git-commit --agent claude-code --scope user
gh skill install mjun0812/skills git-commit --agent codex --scope project

# Pin to a git tag
gh skill install mjun0812/skills git-commit@v1.0.0

# Update
gh skill update
```

### [apm](https://github.com/microsoft/apm)

apm 0.38以上を前提とする。

```bash
# Install the whole repo (registered as a plugin in Claude Code)
apm install mjun0812/skills

# Install specific skills (in Claude Code, project scope only)
apm install mjun0812/skills --skill git-commit

# Install a single skill by subpath (also works with -g)
apm install mjun0812/skills/skills/git/git-commit

# Specify target harnesses
apm install mjun0812/skills -t claude,codex

# Pin to a git tag
apm install mjun0812/skills#v1.0.0

# Update
apm update
```

## Skills

`auto-invoke`列が×のskillは、ユーザーが名前で指定したときだけ実行される。

### [git](skills/git) / [github](skills/github)

| skill                                                                             | auto-invoke | 説明                                                                                       |
| --------------------------------------------------------------------------------- | :---------: | ------------------------------------------------------------------------------------------ |
| [git-commit](skills/git/git-commit/README_ja.md)                                  |      ○      | 現在の変更を確認してConventional Commits形式でコミットする                                 |
| [git-fix-conflict](skills/git/git-fix-conflict/README_ja.md)                      |      ○      | merge・rebase・cherry-pickなどで発生したコンフリクトを検出して解消する                     |
| [github-fix-ci](skills/github/github-fix-ci/README_ja.md)                         |      ○      | CIの失敗を分析して自動修正する                                                             |
| [github-issue-create](skills/github/github-issue-create/README_ja.md)             |      ○      | 素材の主張を裏取りし、関連Issueを検索してからGitHub Issueを1件作成する                     |
| [github-issue-resolve](skills/github/github-issue-resolve/README_ja.md)           |      ○      | issueを起点に「調査 → worktree作成 → 実装 → PR作成」を一気通貫で実行する                   |
| [github-issue-update](skills/github/github-issue-update/README_ja.md)             |      ×      | open issueを横断的に点検し、close・追記・ラベル変更を承認の上で一括反映する                |
| [github-pr-create](skills/github/github-pr-create/README_ja.md)                   |      ○      | 現在のbranchからPull Requestを作成する                                                     |
| [github-pr-fix](skills/github/github-pr-fix/README_ja.md)                         |      ○      | PRの全問題 (コンフリクト、CI失敗、レビューコメント) を検出してworktree内で修正する         |
| [github-pr-review](skills/github/github-pr-review/README_ja.md)                   |      ○      | Finder/Verifier SubAgentでPRのコードレビューを行い、レポートとインラインコメントを投稿する |
| [github-resolve-pr-comment](skills/github/github-resolve-pr-comment/README_ja.md) |      ○      | PRのレビューコメントを確認し、対応・返信する                                               |
| [work-report](skills/github/work-report/README_ja.md)                             |      ×      | 期間内のPR・Issue・レビューとエージェントとの会話を集計し、HTMLの作業報告にする            |

`github-pr-create` は[mattpocock/skillsの`pr` skill](https://github.com/mattpocock/skills/tree/main/skills/engineering/pr)を参考にした。

### [delegation](skills/delegation)

| skill                                                                   | auto-invoke | 説明                                                          |
| ----------------------------------------------------------------------- | :---------: | ------------------------------------------------------------- |
| [resume-other-agent](skills/delegation/resume-other-agent/README_ja.md) |      ×      | 別のcoding agentのsession logから直前作業を復元してresumeする |

### [planning](skills/planning)

| skill                                                           | auto-invoke | 説明                                                                      |
| --------------------------------------------------------------- | :---------: | ------------------------------------------------------------------------- |
| [experiment-plan](skills/planning/experiment-plan/README_ja.md) |      ×      | 機械学習の実験計画を対話で詰めて保存する                                  |
| [grill-me](skills/planning/grill-me/README_ja.md)               |      ○      | 計画・設計の分岐点が解消されるまでユーザーへ質問を繰り返す                |
| [grill-self](skills/planning/grill-self/README_ja.md)           |      ○      | 計画・設計の分岐点をagentが調査と自己問答で解消し、意思決定ログを提示する |

### [research](skills/research)

| skill                                                       | auto-invoke | 説明                                                     |
| ----------------------------------------------------------- | :---------: | -------------------------------------------------------- |
| [mjun-research](skills/research/mjun-research/README_ja.md) |      ○      | 日英の公開資料を調べて主張を検証し、根拠と出典を示す     |
| [wiki-eval](skills/research/wiki-eval/README_ja.md)         |      ○      | 知識ベースの質問応答を評価し、回答の根拠と判定理由を示す |

### [review](skills/review)

| skill                                                         | auto-invoke | 説明                                                                                                                           |
| ------------------------------------------------------------- | :---------: | ------------------------------------------------------------------------------------------------------------------------------ |
| [self-review](skills/review/self-review/README_ja.md)         |      ×      | 自分のbranchの変更または1 commitを敵対的にレビューし、検証を通過した指摘だけをGitHubへ投稿せずに返す                           |
| [snapshot-review](skills/review/snapshot-review/README_ja.md) |      ○      | 呼び出し元のskillが用意したsnapshotを敵対的にレビューし、検証を通過した指摘だけを返す。`github-pr-review`と`self-review`が呼ぶ |

### [mjun](skills/mjun)

依頼の振り分けからbriefの作成、実装、検証までをつなぐ開発フローの一式。作業用の文書は、利用先repositoryの`.mjun/`に置く。互いのファイルを相対パスで読むため、7つをまとめてinstallする。

| skill                                                         | auto-invoke | 説明                                                                                                              |
| ------------------------------------------------------------- | :---------: | ----------------------------------------------------------------------------------------------------------------- |
| [mjun-start](skills/mjun/mjun-start/README_ja.md)             |      ○      | 開発作業の依頼を、小さな変更・バグ修正・refactoring・性能改善・新規機能に振り分け、種類に合った重さの流れで進める |
| [mjun-grilling](skills/mjun/mjun-grilling/README_ja.md)       |      ○      | 計画・設計に残る意思決定を、ユーザーへの質問で解決する                                                            |
| [mjun-implement](skills/mjun/mjun-implement/README_ja.md)     |      ○      | briefや設計docを、実装からcommit、PR作成まで進める                                                                |
| [mjun-orchestrate](skills/mjun/mjun-orchestrate/README_ja.md) |      ×      | HerdrかRexのpaneで複数のworker agentを動かし、ユーザーの代わりに依頼と応答を行う                                  |
| [mjun-review-loop](skills/mjun/mjun-review-loop/README_ja.md) |      ○      | 別のagentのレビューと修正を、指摘がなくなるまで繰り返す                                                           |
| [mjun-principles](skills/mjun/mjun-principles/README_ja.md)   |      ×      | mjun-*のskillが共有する、コードの書き方と作業の進め方の原則と索引。ほかのmjun-*のskillが読む                      |
| [mjun-rule-lint](skills/mjun/mjun-rule-lint/README_ja.md)     |      ○      | 文章で書かれたコード規約を、repositoryに含めないlocalのlintに変換する                                             |

`mjun-implement` の `principles/` は、[cursor/plugins](https://github.com/cursor/plugins)のpstack(MIT License)のprincipleを元にしている。

### [prompts](skills/prompts)

| skill                                                            | auto-invoke | 説明                                                                                     |
| ---------------------------------------------------------------- | :---------: | ---------------------------------------------------------------------------------------- |
| [harness-audit](skills/prompts/harness-audit/README_ja.md)       |      ×      | `claude-api`の`harness-audit`を呼び、古いモデル向けに書かれたharnessのコードを監査する   |
| [prompt-audit](skills/prompts/prompt-audit/README_ja.md)         |      ×      | `claude-api`の`prompt-audit`を呼び、モデルやprojectに合わなくなったprompt textを監査する |
| [prune-agent-text](skills/prompts/prune-agent-text/README_ja.md) |      ×      | agent向けテキストを監査し、コード・型・lint・テストへ置き換えて削減する                  |
| [prune-test](skills/prompts/prune-test/README_ja.md)             |      ×      | コードベース内の全テストを精査し、削除・統合できるテストをリストアップする               |

`harness-audit`と`prompt-audit`は、[anthropics/skills](https://github.com/anthropics/skills/tree/main/skills/claude-api)の`claude-api` skillを呼ぶaliasである。`claude-api`が無い環境では、同じrepositoryから手順を取得して実行する。

`prune-agent-text` skillは、[poteto氏の投稿](https://x.com/poteto/status/2128595523787431957)を元に作成。

`prune-test` skillは、[catnose氏の投稿](https://x.com/catnose99/status/2098238001403113924)を元に作成。

### [agent-skill](skills/agent-skill)

| skill                                                            | auto-invoke | 説明                                                                                               |
| ---------------------------------------------------------------- | :---------: | -------------------------------------------------------------------------------------------------- |
| [writing-skills](skills/agent-skill/writing-skills/README_ja.md) |      ○      | skillを作成・編集・レビューする。skillなしとskillありでsubagentに実行させ、agentが従うかを確かめる |

### [writing](skills/writing)

| skill                                                                            | auto-invoke | 説明                                                     |
| -------------------------------------------------------------------------------- | :---------: | -------------------------------------------------------- |
| [cognitive-rhythm-writing](skills/writing/cognitive-rhythm-writing/README_ja.md) |      ○      | 説明的な文章に緩急を設計するための規範                   |
| [japanese-tech-writing](skills/writing/japanese-tech-writing/README_ja.md)       |      ○      | 日本語の技術文書・書籍原稿の文章規範                     |
| [japanese-writing](skills/writing/japanese-writing/README_ja.md)                 |      ○      | 日本語の文章を、文書の種類に合った規範で書く、または直す |
| [stop-ai-slop-jp](skills/writing/stop-ai-slop-jp/README_ja.md)                   |      ○      | AIで書いた日本語を自然で読みやすい文章に書き直す         |

`cognitive-rhythm-writing` skillは、[k16shikano氏の原文](https://gist.github.com/k16shikano/eb2929f13ed19c97188393d297be8432)をもとに改変した。

`japanese-tech-writing` skillは、[k16shikano氏の原文](https://gist.github.com/k16shikano/fd287c3133457c4fd8f5601d34aa817d)をもとに改変した。原文はUnlicenseで公開されている。

`japanese-writing` skillは、`japanese-tech-writing`と`stop-ai-slop-jp`の規範を1つにまとめ、[nanaism/yomiyasu](https://github.com/nanaism/yomiyasu)を参考にした。

### [design](skills/design)

| skill                                                       | auto-invoke | 説明                                                                                    |
| ----------------------------------------------------------- | :---------: | --------------------------------------------------------------------------------------- |
| [mjun-ui-design](skills/design/mjun-ui-design/README_ja.md) |      ×      | UIやWebページのdesign規範と、mjunの好みをまとめた索引。当てはまるものを読んで画面を作る |

`mjun-ui-design` のdesign規範は、[shadcn/ui](https://ui.shadcn.com)を参考にした。

### [docs](skills/docs)

| skill                                         | auto-invoke | 説明                                                                             |
| --------------------------------------------- | :---------: | -------------------------------------------------------------------------------- |
| [doc-sync](skills/docs/doc-sync/README_ja.md) |      ×      | ドキュメントと実装の乖離を検出して更新する                                       |
| [exhtml](skills/docs/exhtml/README_ja.md)     |      ○      | 概念や仕組みを、用語集・図・ダーク/ライト切替付きの1枚のHTMLで解説する           |
| [flowhtml](skills/docs/flowhtml/README_ja.md) |      ○      | アプリの画面UIを再現し、画面遷移をFigma/Miro風の無限キャンバスHTMLとして作成する |

### [tools](skills/tools)

| skill                                                          | auto-invoke | 説明                                                                         |
| -------------------------------------------------------------- | :---------: | ---------------------------------------------------------------------------- |
| [duckdb](skills/tools/duckdb/README_ja.md)                     |      ○      | レコード型のデータファイルを、DuckDB CLIでschemaを確かめてから集計・変換する |
| [ghostty-control](skills/tools/ghostty-control/README_ja.md)   |      ○      | macOSのGhosttyのwindow・tab・terminalをAppleScriptで操作する                 |
| [terminal-browser](skills/tools/terminal-browser/README_ja.md) |      ○      | terminal-browserでページをターミナルのpaneに表示し、開いているタブを操作する |
| [x-read](skills/tools/x-read/README_ja.md)                     |      ○      | Xの投稿をURLから無料で読み、検索とブックマークの取得だけX APIを使う          |

### Skill's Dependencies

```mermaid
flowchart LR
    github-issue-resolve --> git-commit & github-pr-create
    github-pr-create --> git-commit
    github-pr-fix --> git-fix-conflict & github-fix-ci & github-resolve-pr-comment
    github-pr-review & self-review --> snapshot-review
    mjun-start --> mjun-implement & mjun-review-loop & git-commit & github-pr-create
    mjun-implement --> mjun-start & mjun-review-loop & mjun-rule-lint & git-commit & github-pr-create & github-resolve-pr-comment
    mjun-review-loop --> self-review & git-commit
    mjun-implement -.-> agent-browser
    mjun-orchestrate -.-> herdr & rex
    cognitive-rhythm-writing --> japanese-tech-writing
    exhtml -.-> japanese-writing & japanese-tech-writing & cognitive-rhythm-writing & stop-ai-slop-jp
```

実線は必須の呼び出し、点線は任意の呼び出し(installされていれば読み込む)を表す。`mjun-orchestrate` は、動いているmultiplexerに合わせて `herdr` か `rex` を読み込む。`herdr`、`rex`、`agent-browser` は、このrepositoryの外で配布されているskillである。

外部ツールへの依存は次のとおり。任意のツールは、無ければそのツールを使う部分だけを省く。詳細はskillごとのREADMEを参照。

| skill                       | 必須                                                 | 任意                              |
| --------------------------- | ---------------------------------------------------- | --------------------------------- |
| `git-commit`                | `git`                                                | -                                 |
| `git-fix-conflict`          | `git`, `gh`                                          | -                                 |
| `github-fix-ci`             | `git`, `gh`                                          | -                                 |
| `github-issue-create`       | `gh`                                                 | -                                 |
| `github-issue-resolve`      | `git`, `gh`                                          | -                                 |
| `github-issue-update`       | `gh`                                                 | -                                 |
| `github-pr-create`          | `git`, `gh`                                          | -                                 |
| `github-pr-fix`             | `git`, `gh`, `jq`                                    | -                                 |
| `github-pr-review`          | `git`, `gh`, `jq`, `python3`                         | -                                 |
| `github-resolve-pr-comment` | `git`, `gh`, `jq`                                    | -                                 |
| `work-report`               | `git`, `gh`, `jq`, `python3` (3.11+)                 | -                                 |
| `resume-other-agent`        | `git`, `rg`, `jq`                                    | `sqlite3`, `lsof`, `zstd`         |
| `experiment-plan`           | -                                                    | `oxfmt`                           |
| `self-review`               | `git`, `gh`, `jq`                                    | `hunk`, `herdr`                   |
| `snapshot-review`           | `git`                                                | -                                 |
| `mjun-start`                | `git`, `gh`, `zsh`                                   | -                                 |
| `mjun-implement`            | `git`, `gh`, `zsh`, `shasum`                         | `gitleaks`, `curl`, `tmux`        |
| `mjun-orchestrate`          | `herdr`か`rex`, `git`, `jq`, `zsh`                   | -                                 |
| `mjun-review-loop`          | `git`, `gh`, `zsh`                                   | `herdr`か`rex`, `jq`              |
| `mjun-principles`           | -                                                    | -                                 |
| `mjun-rule-lint`            | `ast-grep`, `git`, `zsh`                             | -                                 |
| `writing-skills`            | -                                                    | `claude` CLI, `codex` CLI, `git`  |
| `mjun-ui-design`            | -                                                    | -                                 |
| `exhtml`                    | `python3`                                            | -                                 |
| `flowhtml`                  | `python3`                                            | -                                 |
| `duckdb`                    | `duckdb` CLI (1.5+)                                  | -                                 |
| `ghostty-control`           | macOS, Ghostty (1.4+)                                | -                                 |
| `terminal-browser`          | `terminal-browser` CLI, kitty graphics対応のterminal | -                                 |
| `x-read`                    | `curl`, `jq`                                         | `xurl` (検索とブックマークの取得) |

## ローカルでのテスト

Claude Code用の `.claude/skills/` とCodex用の `.agents/skills/` に、各skillへのsymlinkをcommitしてある。このrepoで起動すれば、working treeのskillを試せる。

symlinkは [scripts/link_skills.py](scripts/link_skills.py) が生成する。skillを追加・削除・改名したときは、prekのhookがsymlinkを貼り直してcommitを止めるので、変更をstageしてcommitし直す。CIも同じhookで、symlinkの貼り忘れを検出する。

同じskillを `~/.claude/skills/` や `~/.agents/skills/` にもinstallしている場合は、次のようにする。

- Claude Code: user側が優先されるため、`claude --setting-sources project,local` で起動する。userのCLAUDE.md・hook・権限設定も読まれなくなる。
- Codex: 両方が一覧に出るため、試す間だけ `~/.agents/skills/` から外す。

## Release

リリースはmise taskで行う。

```bash
mise run release 0.2.0
```

`.claude-plugin/plugin.json` と `.codex-plugin/plugin.json` へversionをsyncしてcommitし、`v0.2.0` タグを作成してpushする。tagのpushで [release.yml](.github/workflows/release.yml) が起動し、tagとmanifestのversion一致を検証した上でGitHub Releaseを自動作成する。
