# 小さな変更

SubAgentを使わずこのセッションで直接直す。

## 条件

すべて満たすときだけ使う。1つでも外れたら合う種類へ切り替える。

- 変えるmoduleが1つ
- 永続化するデータ形式(DB schema・保存ファイル形式)を変えない
- 既存の公開された振る舞い(CLI出力・API応答・設定の意味)を変えない(新しいoptionやsubcommandの追加は可)
- 調べても人間が決めるべき分岐(外から見える名前・既定値・仕様解釈)が残らない
- 既存の振る舞いの誤りを直す変更ではない(バグ修正)

## 進め方

1. **worktreeの準備**: 対象ファイルに未commit変更があれば先に確認する。起動場所がこの依頼用のcleanなlinked worktree(base branch以外)なら再利用し、無ければ現在のcommitから`<type>/<slug>` branchと専用worktreeを作る(失敗時は中止)。以降の操作はすべてworktree内(`<repo-root>`)で行う。メインrepositoryに`.mjun`があればworktree内にsymlinkを張る
2. **判断と先行テスト**: 依頼で未指定の細部はコードと文書を根拠に決めて控える。新しい振る舞いを足すときは、production codeの前に公開interfaceから確かめるテスト(依頼の例と空・該当なし・繰り返しなどの境界)を書き、変更前に失敗することを確かめる。文言や設定値だけの変更では不要
3. **実装**: 依頼の範囲を直し、手順2のテストを通す。触るファイルに規約(`AGENTS.md`・`CLAUDE.md`)違反があれば、振る舞いを変えずに直せる範囲で直す。利用者向け文書(READMEなど)に使い方があるなら、足した振る舞いも追記する
4. **自動チェック**: repositoryの自動化(CI・タスクランナー・manifest)から変更ファイルに関係するlint・型チェック・テストを選ぶ。worktree外に`mktemp -d`で`<run-dir>`を作り、コマンドを`<run-dir>/commands`へ1行ずつ書く。`.mjun/lint/`があれば`zsh <skill-dir>/../mjun-rule-lint/scripts/run_local_lint.sh <repo-root> HEAD`も加える。`zsh <skill-dir>/../mjun-implement/scripts/run_checks.sh <repo-root> <run-dir> direct <run-dir>/commands`で実行し、範囲内で直せなければ重い種類へ切り替える
5. **実物確認**: 新しい振る舞いを足したときは、`.mjun/verify/README.md`(無ければREADME等の起動方法)でアプリを1回動かし、依頼の例どおりに観察する
6. **IDチェックと差分確認**: `zsh <skill-dir>/../mjun-implement/scripts/check_internal_ids.sh diff HEAD`を実行する。差分全体を読み、不要な変更や既存振る舞いの変化が無いことを確かめる(変化があれば重い種類へ切り替える)
7. **commit・PR**: Skill toolで`git-commit`を呼び(commit本文に決めたことと直した規約違反を書く)、依頼が別のagentのレビューを求めていればSkill toolで`mjun-review-loop`を呼ぶ。PRを作る場合は続けてSkill toolで`github-pr-create`を呼ぶ(Issue起点なら番号を`spec`へ渡す)。worktreeとbranchは残し、絶対パスとbranch名を結果へ添える
8. **報告**: agentが決めたことを1行ずつ並べて報告する

## 重い種類へ切り替える合図

- 既存の振る舞いの変更、または既存の誤りの修正だと分かった
- 依頼に無い、人間が決めるべき分岐を見つけた
- 変更が複数moduleに広がる、または永続データ形式の変更が必要になった
