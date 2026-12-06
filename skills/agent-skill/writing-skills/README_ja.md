# writing-skills

[English](README.md)

agent skillをテストファーストで作成・編集し、既存のskillをレビューする。作成・編集では、skillが存在しない状態でsubagentにプレッシャーシナリオを実行して失敗の様子を記録し、その失敗に対処するskillを書き、subagentが従うようになるまで再実行して、見つかった抜け道を塞ぐ。テスト駆動開発のRED-GREEN-REFACTORサイクルをskill文書に適用したもの。

レビューでは、skillを編集せず、同じシナリオをskillなしとskillありで実行して、問題ごとに根拠と修正案を報告する。

## 使い方

- 「skillを作って」
- 「このskillを直して」
- 「このskillをレビューして」「このskillを評価して」
- deploy前にskillの動作を確かめるとき

## 動作

- テストケースをsubagentによるプレッシャーシナリオとして定義し、skillなしのbaselineの失敗を観察し、その失敗に対処する最小限のskillを書き、従うことを検証する。
- agentが使う新しい言い訳を見つけて塞ぎ、再検証することでrefactorする。
- descriptionを書いた、または変えたときは、trigger testでskillが選ばれるかを確かめる([references/trigger-test.md](references/trigger-test.md))。git管理下のskillでは、`scripts/description-changed.sh`がdescriptionを変えたかどうかを判定する。
- skillの種類(technique、pattern、reference)、ディレクトリ構成、`SKILL.md`の構造、発見されやすいdescriptionの最適化を扱う。
- 個人用のskillは実行環境のskillsディレクトリに置く(Claude Codeでは`~/.claude/skills/`)。
- 必須の前提知識であるテスト駆動開発は`references/test-driven-development.md`に同梱している。このskillからだけ読まれ、通常の実装作業では単独で発動しない。
- そのほかの同梱資料: `anthropic-best-practices.md`、`testing-skills-with-subagents.md`、`persuasion-principles.md`、`CLAUDE_MD_TESTING.md`。

### レビュー

- 対象は、依頼で指定したskillディレクトリまたは`SKILL.md`。複数指定できる。対象のskillも、その他のファイルも編集しない。
- 読むだけで真偽が決まる項目(frontmatter、参照先の実在、skillディレクトリ内で完結しているか、完了条件と副作用の範囲、本文の行数)を確かめる。それ以外の点は、実行結果にagentの失敗として現れたときだけ問題にする。
- trigger testで、descriptionからskillが選ばれるかを確かめる。発動すべき場面と紛らわしい隣接場面を10件前後作ってユーザーに確認し、skillの一覧(nameとdescriptionだけ)を渡したsubagent 5つに、どのskillを読み込むかを並列で答えさせる。main sessionと別のclientのCLI(Claude Codeなら`codex exec`、Codexなら`claude -p`)でも同じpromptを5回試し、CLIが無ければskipする。期待どおりだったのが5回中3回以下の場面があれば問題として報告する([references/trigger-test.md](references/trigger-test.md))。
- 同じシナリオを、skillなしとskillありのsubagentに一時ディレクトリの中で実行させ、agentが従うかを比べる。外部へ書き込む手順(push、PRやIssueの作成、投稿)は実行させない。
- 出力はskillごとのレポートで、実行結果の表、trigger testの結果、問題ごとの根拠と修正案を含む([references/reviewing-skills.md](references/reviewing-skills.md))。

## 依存

- subagent: baselineと遵守確認のシナリオ実行、およびtrigger testに使う。
- 任意: `codex`、`claude`は、別のclientでのtrigger testに使う。無ければその部分をskipする。
- 任意: `git`は、`scripts/description-changed.sh`がdescriptionを変えたかどうかを判定するのに使う。
- 任意: `scripts/render-graphs.js`は`SKILL.md`内の`dot`図をSVGに描画する。Node.jsとGraphviz(`dot`)が必要。

obra/superpowers v6.4.2の`writing-skills` skillをもとに改変した(MIT License、[LICENSE](LICENSE)を参照)。

手順の詳細は[SKILL.md](SKILL.md)を参照。
