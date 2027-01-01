# 小さな変更

起動場所がこの依頼用のcleanなlinked worktree (base branch以外)なら使う。無ければ現在のcommitから`<type>/<slug>`のbranchと専用のworktreeを作り、メインのrepositoryに`.mjun`があればsymlinkで張る。

- 新しい振る舞いは、境界入力も含めて先にテストを書き、失敗を確かめてから実装する。READMEなどの利用者向け文書に使い方を追記する
- 触るファイルにある規約(`AGENTS.md`・`CLAUDE.md`)違反も、振る舞いを変えずに直す
- repositoryのテストとlintに加えて、`zsh <skill-dir>/../mjun-rule-lint/scripts/run_local_lint.sh <worktree> HEAD`を通す
- 新しい振る舞いはアプリを動かして確かめる。`.mjun/verify/README.md`があればそれに従う

自分で決めた細部は、入力条件ごとに`- <条件> → <振る舞い>`を1行ずつ書く。Skill toolで`git-commit`を呼び、その一覧と直した規約違反を本文に書く。別のagentのレビューを頼まれたらSkill toolで`mjun-review-loop`を、PRを作るならSkill toolで`github-pr-create`を呼ぶ。worktreeとbranchは残し、種類と理由、worktreeの絶対パス、branch名、同じ一覧を報告する。
