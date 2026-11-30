# skills

[English](README.md)

My [Agent Skills](https://agentskills.io).

## Skills

### [git](skills/git) / [github](skills/github)

| skill                                                                             | 説明                                                                                       |
| --------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------ |
| [git-commit](skills/git/git-commit/README_ja.md)                                  | 現在の変更を確認してConventional Commits形式でコミットする                                 |
| [git-fix-conflict](skills/git/git-fix-conflict/README_ja.md)                      | merge・rebase・cherry-pickなどで発生したコンフリクトを検出して解消する                     |
| [git-squash](skills/git/git-squash/README_ja.md)                                  | 現在のbranchのcommitをsquash・整理し、必要に応じてforce-with-leaseでpushする               |
| [github-fix-ci](skills/github/github-fix-ci/README_ja.md)                         | CIの失敗を分析して自動修正する                                                             |
| [github-issue-create](skills/github/github-issue-create/README_ja.md)             | 素材の主張を裏取りし、関連Issueを検索してからGitHub Issueを1件作成する                     |
| [github-issue-polish](skills/github/github-issue-polish/README_ja.md)             | GitHub issueを「issueだけで実装できる」状態まで磨き上げる                                  |
| [github-issue-resolve](skills/github/github-issue-resolve/README_ja.md)           | issueを起点に「調査 → worktree作成 → 実装 → PR作成」を一気通貫で実行する                   |
| [github-issue-update](skills/github/github-issue-update/README_ja.md)             | open issueを横断的に点検し、close・追記・ラベル変更を承認の上で一括反映する                |
| [github-pr-create](skills/github/github-pr-create/README_ja.md)                   | 現在のbranchからPull Requestを作成する                                                     |
| [github-pr-fix](skills/github/github-pr-fix/README_ja.md)                         | PRの全問題 (コンフリクト、CI失敗、レビューコメント) を検出してworktree内で修正する         |
| [github-pr-review](skills/github/github-pr-review/README_ja.md)                   | Finder/Verifier SubAgentでPRのコードレビューを行い、レポートとインラインコメントを投稿する |
| [github-resolve-pr-comment](skills/github/github-resolve-pr-comment/README_ja.md) | PRのレビューコメントを確認し、対応・返信する                                               |
| [work-report](skills/github/work-report/README_ja.md)                             | 期間内のPR・Issue・レビューとエージェントとの会話を集計し、HTMLの作業報告にする            |

`github-pr-create` は[mattpocock/skillsの`pr` skill](https://github.com/mattpocock/skills/tree/main/skills/engineering/pr)を参考にした。

### [delegation](skills/delegation)

| skill                                                                   | 説明                                                                    |
| ----------------------------------------------------------------------- | ----------------------------------------------------------------------- |
| [claude](skills/delegation/claude/README_ja.md)                         | Claude Code CLIを非対話モードで呼び出し、相談または作業委譲の結果を得る |
| [codex](skills/delegation/codex/README_ja.md)                           | Codex CLIを非対話モードで呼び出し、相談または作業委譲の結果を得る       |
| [resume-other-agent](skills/delegation/resume-other-agent/README_ja.md) | 別のcoding agentのsession logから直前作業を復元してresumeする           |

### [planning](skills/planning)

| skill                                                           | 説明                                                                      |
| --------------------------------------------------------------- | ------------------------------------------------------------------------- |
| [experiment-plan](skills/planning/experiment-plan/README_ja.md) | 機械学習の実験計画を対話で詰めて保存する                                  |
| [grill-me](skills/planning/grill-me/README_ja.md)               | 計画・設計の分岐点が解消されるまでユーザーへ質問を繰り返す                |
| [grill-self](skills/planning/grill-self/README_ja.md)           | 計画・設計の分岐点をagentが調査と自己問答で解消し、意思決定ログを提示する |

### [review](skills/review)

| skill                                                 | 説明                                                                                                 |
| ----------------------------------------------------- | ---------------------------------------------------------------------------------------------------- |
| [self-review](skills/review/self-review/README_ja.md) | 自分のbranchの変更または1 commitを敵対的にレビューし、検証を通過した指摘だけをGitHubへ投稿せずに返す |
| [test-prune](skills/review/test-prune/README_ja.md)   | コードベース内の全テストを精査し、削除・統合できるテストをリストアップする                           |

`test-prune` skillは、[catnose氏の投稿](https://x.com/catnose99/status/2098238001403113924)を元に作成。

### [agent-skill](skills/agent-skill)

| skill                                                            | 説明                                                                                   |
| ---------------------------------------------------------------- | -------------------------------------------------------------------------------------- |
| [skill-review](skills/agent-skill/skill-review/README_ja.md)     | Agent skill (SKILL.md) の品質を採点し、修正案をレポートする                            |
| [writing-skills](skills/agent-skill/writing-skills/README_ja.md) | skillなしでsubagentが失敗する様子を先に観察し、従うようになるまでskillを作成・修正する |

`writing-skills` skillは、[obra/superpowers v6.4.2の`writing-skills` skill](https://github.com/obra/superpowers/tree/v6.4.2/skills/writing-skills)をもとに改変した。同じrepoの`test-driven-development` skillは、独立したskillとしてinstallせず`references/`へ同梱している。原文はMIT Licenseで公開されており、ライセンス文は`skills/agent-skill/writing-skills/LICENSE`に置いている。

### [research](skills/research)

| skill                                                       | 説明                                                                                          |
| ----------------------------------------------------------- | --------------------------------------------------------------------------------------------- |
| [deep-research](skills/research/deep-research/README_ja.md) | テーマをdeep researchして引用付きの調査メモを提示し、確認のうえカレントディレクトリに保存する |

### [writing](skills/writing)

| skill                                                                            | 説明                                                     |
| -------------------------------------------------------------------------------- | -------------------------------------------------------- |
| [cognitive-rhythm-writing](skills/writing/cognitive-rhythm-writing/README_ja.md) | 説明的な文章に緩急を設計するための規範                   |
| [japanese-tech-writing](skills/writing/japanese-tech-writing/README_ja.md)       | 日本語の技術文書・書籍原稿の文章規範                     |
| [japanese-writing](skills/writing/japanese-writing/README_ja.md)                 | 日本語の文章を、文書の種類に合った規範で書く、または直す |
| [stop-ai-slop-jp](skills/writing/stop-ai-slop-jp/README_ja.md)                   | AIで書いた日本語を自然で読みやすい文章に書き直す         |

`cognitive-rhythm-writing` skillは、[k16shikano氏の原文](https://gist.github.com/k16shikano/eb2929f13ed19c97188393d297be8432)をもとに改変した。

`japanese-tech-writing` skillは、[k16shikano氏の原文](https://gist.github.com/k16shikano/fd287c3133457c4fd8f5601d34aa817d)をもとに改変した。原文はUnlicenseで公開されている。

`japanese-writing` skillは、`japanese-tech-writing`と`stop-ai-slop-jp`の規範を1つにまとめ、[nanaism/yomiyasu](https://github.com/nanaism/yomiyasu)を参考にした。

### [docs](skills/docs)

| skill                                           | 説明                                                                        |
| ----------------------------------------------- | --------------------------------------------------------------------------- |
| [chat-note](skills/docs/chat-note/README_ja.md) | 会話で調査・検討した内容を日本語のMarkdown1ファイルにまとめる               |
| [doc-sync](skills/docs/doc-sync/README_ja.md)   | ドキュメントと実装の乖離を検出して更新する                                  |
| [exhtml](skills/docs/exhtml/README_ja.md)       | 概念や仕組みを、用語集・図・ダーク/ライト切替付きの1枚のHTMLで解説する      |
| [exmd](skills/docs/exmd/README_ja.md)           | 概念や仕組みを、用語表・目次・Mermaid図付きの1枚のMarkdown (GFM) で解説する |

### [tools](skills/tools)

| skill                                                        | 説明                                                                         |
| ------------------------------------------------------------ | ---------------------------------------------------------------------------- |
| [duckdb](skills/tools/duckdb/README_ja.md)                   | レコード型のデータファイルを、DuckDB CLIでschemaを確かめてから集計・変換する |
| [ghostty-control](skills/tools/ghostty-control/README_ja.md) | macOSのGhosttyのwindow・tab・terminalをAppleScriptで操作する                 |
| [wezterm-control](skills/tools/wezterm-control/README_ja.md) | weztermのpane・tab・windowを `wezterm cli` で操作する                        |

### Skill's Dependencies

```mermaid
flowchart LR
    github-issue-resolve --> git-commit & github-pr-create
    github-pr-create --> git-commit
    github-pr-fix --> git-fix-conflict & github-fix-ci & github-resolve-pr-comment
    cognitive-rhythm-writing --> japanese-tech-writing
    exhtml -.-> japanese-writing & japanese-tech-writing & cognitive-rhythm-writing & stop-ai-slop-jp
    exmd -.-> japanese-writing & japanese-tech-writing
```

実線は必須の呼び出し、点線は任意の呼び出し(installされていれば読み込む)を表す。

外部ツールへの依存は次のとおり。任意のツールは、無ければそのツールを使う部分だけを省く。詳細はskillごとのREADMEを参照。

| skill                       | 必須                                 | 任意                      |
| --------------------------- | ------------------------------------ | ------------------------- |
| `git-commit`                | `git`                                | -                         |
| `git-fix-conflict`          | `git`, `gh`                          | -                         |
| `git-squash`                | `git`, `gh`                          | -                         |
| `github-fix-ci`             | `git`, `gh`                          | -                         |
| `github-issue-create`       | `gh`                                 | -                         |
| `github-issue-polish`       | `git`, `gh`                          | -                         |
| `github-issue-resolve`      | `git`, `gh`                          | -                         |
| `github-issue-update`       | `gh`                                 | -                         |
| `github-pr-create`          | `git`, `gh`                          | -                         |
| `github-pr-fix`             | `git`, `gh`                          | -                         |
| `github-pr-review`          | `git`, `gh`, `jq`, `python3`         | -                         |
| `github-resolve-pr-comment` | `git`, `gh`                          | -                         |
| `work-report`               | `git`, `gh`, `jq`, `python3` (3.11+) | -                         |
| `claude`                    | `claude` CLI                         | -                         |
| `codex`                     | `codex` CLI                          | -                         |
| `resume-other-agent`        | `git`, `rg`, `jq`                    | -                         |
| `experiment-plan`           | -                                    | `oxfmt`                   |
| `self-review`               | `git`, `gh`, `jq`                    | `hunk`, `herdr`           |
| `skill-review`              | `shellcheck`, `shfmt`, `ruff`        | `claude` CLI, `codex` CLI |
| `writing-skills`            | -                                    | Graphviz (`dot`)          |
| `deep-research`             | `oxfmt`                              | -                         |
| `exhtml`                    | `python3`                            | -                         |
| `exmd`                      | `python3`                            | -                         |
| `duckdb`                    | `duckdb` CLI (1.5+)                  | -                         |
| `ghostty-control`           | macOS, Ghostty (1.4+)                | -                         |
| `wezterm-control`           | `wezterm` CLI                        | -                         |

### Agents

github-pr-review skillとself-review skillは、[agents/.apm/agents/](agents/.apm/agents/) に定義された次の3つのレビュー用agentを使う。

| agent                                                                    | 役割                                                                                                       |
| ------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------- |
| [`code-reviewer-finder`](agents/.apm/agents/code-reviewer-finder.md)     | 変更全体から、確定前に解消すべき問題の候補を探し、再現のコマンド列を添える                                 |
| [`code-reviewer-claim`](agents/.apm/agents/code-reviewer-claim.md)       | PR本文が述べる検証の結果、範囲、影響範囲を実コードで確かめ、説明と実際の結果との食い違いを探す             |
| [`code-reviewer-verifier`](agents/.apm/agents/code-reviewer-verifier.md) | finderとclaimが出した候補を1件ずつ実行して反証し、`confirmed` の候補を再現できたものと未証明のものに分ける |

agentはClaude Code pluginとapmで配布される。agentごとの`tools`制限は指定せず、利用できるtoolと権限は各実行環境の設定に従う。OpenCodeでは`mode: subagent`によりsubagentとして読み込まれる。`apm install -t codex` ではCodexのagent形式へ変換される。その他の方法でinstallした場合、skillは同じpromptを汎用のSubAgentへ渡して代替する。

## Installation

- plugin: mjun0812/skillをrepositoryとして扱い、skillを選択してinstallする。
- npx skills / gh skills / apm: 欲しいskillだけを選んでファイルとしてコピーする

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
codex plugin add mjun-skills
codex plugin marketplace upgrade mjun
codex plugin remove mjun-skills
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

```bash
# Install all skills
apm install mjun0812/skills

# Install specific skills (persisted to apm.yml / apm.lock.yaml)
apm install mjun0812/skills --skill git-commit

# Install a single skill by subpath
apm install mjun0812/skills/skills/git/git-commit

# Install the reviewer agents only (use with skills installed by subpath)
apm install mjun0812/skills/agents

# Specify target harnesses
apm install mjun0812/skills -t claude,codex

# Pin to a git tag
apm install mjun0812/skills#v1.0.0

# Update
apm update
```

apm 0.37以降は、このrepoをClaude Code向けにはpluginとして扱う。そのためClaude Codeへのinstall結果は、指定方法とscopeで変わる(apm 0.38.0で確認)。

| 指定方法                     | project scope                                               | user scope (`-g`)                                    |
| ---------------------------- | ----------------------------------------------------------- | ---------------------------------------------------- |
| repo全体                     | pluginとして登録され、skill名は `mjun-skills:<name>` になる | 同じ                                                 |
| `--skill` / `skills:` で選択 | `.claude/skills/` へcopyされる                              | installされない(`Parked native plugin` と警告が出る) |
| subpath                      | `.claude/skills/` へcopyされる                              | `~/.claude/skills/` へcopyされる                     |

`-g` でskillを選んでClaude Codeへ入れる場合は、subpathで1件ずつ指定する。subpathの指定ではagentが入らないため、`mjun0812/skills/agents` も指定する。Claude Code以外のtargetには、どの指定方法でもfileがcopyされる。

### 廃止されたskillの扱い

このrepoから削除されたskillの扱いは、install方法によって異なる。

| 方法                       | 挙動                                                                |
| -------------------------- | ------------------------------------------------------------------- |
| Claude Code / Codex plugin | 更新時に自動で削除される (バンドル全体が置き換わるため)             |
| apm                        | 更新時に自動で削除される (lockfileを基にstale fileとして掃除される) |
| npx skills / gh skill      | ローカルコピーが残るため、手動で削除する                            |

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
